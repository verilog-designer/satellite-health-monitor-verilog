`timescale 1ns/1ps
//======================================================
// TESTBENCH for top_module (Satellite Health Monitor)
// - Behavioral 10-bit SPI ADC model (4 channels)
// - 10 directed test cases, self-checking
// - Prints a datasheet-style table to the Tcl console
//======================================================
module top_module_tb;

    parameter CLK_PERIOD  = 10;   // 100 MHz
    parameter SPI_CLK_DIV = 4;

    // DUT I/O
    reg  clk;
    reg  reset_n;
    reg  adc_dout;

    wire adc_cs;
    wire adc_clk;
    wire adc_din;

    wire system_warning;
    wire system_fault;
    wire alarm;
    wire [3:0] warning_status;
    wire [3:0] fault_status;
    wire [1:0] system_status;

    // Values the ADC model will return for each channel
    reg [9:0] in_voltage;      // channel 0
    reg [9:0] in_current;      // channel 1
    reg [9:0] in_temperature;  // channel 2
    reg [9:0] in_battery;      // channel 3

    // ADC model state
    integer   conv_count;      // number of conversions started
    integer   bit_idx;
    reg [9:0] conv_word;

    integer pass_count;
    integer fail_count;

    //--------------------------------------------------
    // DUT
    //--------------------------------------------------
    top_module #(
        .SPI_CLK_DIV(SPI_CLK_DIV)
    ) DUT (
        .clk(clk),
        .reset_n(reset_n),
        .adc_dout(adc_dout),
        .adc_cs(adc_cs),
        .adc_clk(adc_clk),
        .adc_din(adc_din),
        .system_warning(system_warning),
        .system_fault(system_fault),
        .alarm(alarm),
        .warning_status(warning_status),
        .fault_status(fault_status),
        .system_status(system_status)
    );

    //--------------------------------------------------
    // Clock
    //--------------------------------------------------
    initial clk = 1'b0;
    always #(CLK_PERIOD/2) clk = ~clk;

    //--------------------------------------------------
    // Behavioral SPI ADC model
    //
    // The DUT samples adc_dout on the system-clock edge where
    // adc_clk goes 0 -> 1. So the model:
    //   * loads the word and presents the MSB when CS falls
    //   * moves to the next bit on every FALLING edge of adc_clk
    // Data therefore changes half an SPI period away from the
    // DUT sampling point -> no race condition.
    //
    // The DUT sends no channel address on adc_din, so the model
    // simply serves channels in the same fixed order the ADC
    // controller requests them: 0,1,2,3,0,1,2,3,...
    //--------------------------------------------------
    always @(negedge adc_cs) begin
        case (conv_count % 4)
            0: conv_word = in_voltage;
            1: conv_word = in_current;
            2: conv_word = in_temperature;
            default: conv_word = in_battery;
        endcase
        conv_count = conv_count + 1;
        bit_idx  = 9;
        adc_dout = conv_word[9];
    end

    always @(negedge adc_clk) begin
        if ((adc_cs === 1'b0) && (bit_idx > 0)) begin
            bit_idx  = bit_idx - 1;
            adc_dout = conv_word[bit_idx];
        end
    end

    //--------------------------------------------------
    // One test case: apply inputs, wait for fresh data, check, print
    //--------------------------------------------------
    task run_test;
        input integer test_no;
        input [159:0] test_name;          // exactly 20 characters
        input [9:0]   v, c, t, b;
        input [3:0]   exp_warn;
        input [3:0]   exp_fault;
        input [1:0]   exp_stat;
        reg [63:0] stat_str;
        reg        ok;
        begin
            in_voltage     = v;
            in_current     = c;
            in_temperature = t;
            in_battery     = b;

            // 9 conversions started after the change guarantees every
            // channel was converted with the new values at least once
            // (the one already in flight may still carry old data).
            repeat (9) @(negedge adc_cs);
            @(posedge adc_cs);                // last conversion finished
            repeat (10) @(posedge clk);       // store + combinational + alarm reg

            case (system_status)
                2'b00:   stat_str = "NORMAL  ";
                2'b01:   stat_str = "WARNING ";
                2'b10:   stat_str = "CRITICAL";
                default: stat_str = "UNKNOWN ";
            endcase

            ok = (warning_status    == exp_warn)  &&
                 (fault_status      == exp_fault) &&
                 (system_status     == exp_stat)  &&
                 (alarm             == (exp_stat == 2'b10)) &&
                 (DUT.adc_voltage     == v) &&
                 (DUT.adc_current     == c) &&
                 (DUT.adc_temperature == t) &&
                 (DUT.adc_battery     == b);

            if (ok) pass_count = pass_count + 1;
            else    fail_count = fail_count + 1;

            $display("| %2d | %s | %4d | %4d | %4d | %4d | %5d | %7d | %4d | %6d | %b | %b | %1b | %s | %s |",
                     test_no, test_name, v, c, t, b,
                     DUT.voltage_mV, DUT.current_uA,
                     DUT.temperature_C, DUT.battery_mV,
                     warning_status, fault_status, alarm,
                     stat_str, ok ? "PASS" : "FAIL");
        end
    endtask

    //--------------------------------------------------
    // Main sequence
    //--------------------------------------------------
    initial begin
        reset_n        = 1'b0;
        adc_dout       = 1'b0;
        conv_count     = 0;
        bit_idx        = 0;
        conv_word      = 10'd0;
        pass_count     = 0;
        fail_count     = 0;
        in_voltage     = 10'd900;
        in_current     = 10'd200;
        in_temperature = 10'd100;
        in_battery     = 10'd900;

        repeat (5) @(posedge clk);
        @(negedge clk);
        reset_n = 1'b1;

        $display("");
        $display("========================================================================================================================================================================");
        $display("                                         SATELLITE HEALTH MONITORING SYSTEM - SIMULATION RESULTS");
        $display("========================================================================================================================================================================");
        $display("| No | Test condition       |  Vadc |  Iadc |  Tadc |  Badc | V(mV) |  I(uA)  | T(C) | Bat(mV) | Warn | Flt  | A | Status   | Check |");
        $display("|    |                      |       |       |       |       |       |         |      |         | 3210 | 3210 |   |          |       |");
        $display("------------------------------------------------------------------------------------------------------------------------------------------------------------------------");

        //       no  name (20 chars)         V    I    T    B    warn    fault   status
        run_test( 1, "All normal          ", 900, 200, 100, 900, 4'b0000, 4'b0000, 2'b00);
        run_test( 2, "Voltage warning     ", 850, 200, 100, 900, 4'b0001, 4'b0000, 2'b01);
        run_test( 3, "Voltage critical    ", 700, 200, 100, 900, 4'b0000, 4'b0001, 2'b10);
        run_test( 4, "Current warning     ", 900, 280, 100, 900, 4'b0010, 4'b0000, 2'b01);
        run_test( 5, "Current critical    ", 900, 350, 100, 900, 4'b0000, 4'b0010, 2'b10);
        run_test( 6, "Temperature warning ", 900, 200, 140, 900, 4'b0100, 4'b0000, 2'b01);
        run_test( 7, "Temperature critical", 900, 200, 170, 900, 4'b0000, 4'b0100, 2'b10);
        run_test( 8, "Battery warning     ", 900, 200, 100, 840, 4'b1000, 4'b0000, 2'b01);
        run_test( 9, "Battery critical    ", 900, 200, 100, 800, 4'b0000, 4'b1000, 2'b10);
        run_test(10, "Multiple conditions ", 900, 280, 100, 800, 4'b0010, 4'b1000, 2'b10);

        $display("========================================================================================================================================================================");
        $display("Summary: %0d PASSED, %0d FAILED (10 test cases)", pass_count, fail_count);
        if (fail_count == 0) $display("ALL TESTS PASSED");
        else                 $display("SOME TESTS FAILED");
        $display("");

        $finish;
    end

    //--------------------------------------------------
    // Watchdog: stops the simulation if the DUT ever hangs
    //--------------------------------------------------
    initial begin
        #5_000_000;
        $display("ERROR: simulation timeout - ADC/SPI handshake is stuck");
        $finish;
    end
