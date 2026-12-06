`timescale 1ns/1ps
//======================================================
// 9. TOP MODULE
//======================================================
module top_module #(
    parameter SPI_CLK_DIV = 4
)(
    input clk,
    input reset_n,
    input adc_dout,

    output adc_cs,
    output adc_clk,
    output adc_din,

    output system_warning,
    output system_fault,
    output alarm,

    output [3:0] warning_status,
    output [3:0] fault_status,
    output [1:0] system_status
);

    wire [9:0] spi_data;
    wire spi_data_valid;
    wire spi_busy;
    wire spi_start;

    wire [1:0] channel;
    wire channel_data_valid;

    reg [2:0] startup_count;
    reg monitor_enable;

    // Raw ADC readings (FIX: must be wire, they are driven by
    // the output ports of adc_controller, not by this module)
    wire [9:0] adc_voltage;
    wire [9:0] adc_current;
    wire [9:0] adc_temperature;
    wire [9:0] adc_battery;

    // Converted readings
    wire [15:0] voltage_mV;
    wire [31:0] current_uA;
    wire [15:0] temperature_C;
    wire [15:0] battery_mV;

    spi_controller #(
        .CLK_DIV(SPI_CLK_DIV)
    ) SPI (
        .clk(clk),
        .reset_n(reset_n),
        .start(spi_start),
        .adc_dout(adc_dout),
        .adc_cs(adc_cs),
        .adc_clk(adc_clk),
        .adc_din(adc_din),
        .data_out(spi_data),
        .data_valid(spi_data_valid),
        .busy(spi_busy)
    );

    adc_controller ADC (
        .clk(clk),
        .reset_n(reset_n),
        .spi_data(spi_data),
        .spi_done(spi_data_valid),
        .spi_busy(spi_busy),
        .spi_start(spi_start),
        .channel(channel),
        .adc_voltage(adc_voltage),
        .adc_current(adc_current),
        .adc_temperature(adc_temperature),
        .adc_battery(adc_battery),
        .channel_data_valid(channel_data_valid)
    );

    voltage_processor VP (
        .adc_value(adc_voltage),
        .voltage_mV(voltage_mV)
    );

    current_processor CP (
        .adc_value(adc_current),
        .current_uA(current_uA)
    );

    temperature_processor TP (
        .adc_value(adc_temperature),
        .temperature_C(temperature_C)
    );

    battery_processor BP (
        .adc_value(adc_battery),
        .battery_mV(battery_mV)
    );

    threshold_monitor TM (
        .voltage_mV(voltage_mV),
        .current_uA(current_uA),
        .temperature_C(temperature_C),
        .battery_mV(battery_mV),
        .monitor_enable(monitor_enable),
        .warning_status(warning_status),
        .fault_status(fault_status),
        .system_warning(system_warning),
        .system_fault(system_fault),
        .system_status(system_status)
    );

    alarm_controller AC (
        .clk(clk),
        .reset_n(reset_n),
        .system_fault(system_fault),
        .alarm(alarm)
    );

    // Enable monitoring after all four channels are read once
    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            startup_count <= 0;
            monitor_enable <= 0;
        end
        else if (channel_data_valid && !monitor_enable) begin
            if (startup_count == 3) begin
                monitor_enable <= 1;
            end
            else begin
                startup_count <= startup_count + 1'b1;
            end
        end
    end

endmodule


