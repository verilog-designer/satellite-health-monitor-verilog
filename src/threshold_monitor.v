`timescale 1ns / 1ps
//======================================================
// 7. THRESHOLD MONITOR
// warning_status[3:0] and fault_status[3:0]:
// [3] Battery, [2] Temperature,
// [1] Current, [0] Voltage
//======================================================
module threshold_monitor(
    input [15:0] voltage_mV,
    input [31:0] current_uA,
    input [15:0] temperature_C,
    input [15:0] battery_mV,
    input monitor_enable,

    output reg [3:0] warning_status,
    output reg [3:0] fault_status,
    output wire system_warning,
    output wire system_fault,
    output reg [1:0] system_status
);

    always @(*) begin

        warning_status = 4'b0000;
        fault_status   = 4'b0000;

        if (monitor_enable) begin

            // Voltage thresholds
            if (voltage_mV < 2500)
                fault_status[0] = 1'b1;
            else if (voltage_mV < 2800)
                warning_status[0] = 1'b1;
            else if (voltage_mV > 3250)
                fault_status[0] = 1'b1;
            else if (voltage_mV > 3100)
                warning_status[0] = 1'b1;

            // Current thresholds
            if (current_uA > 10000)
                fault_status[1] = 1'b1;
            else if (current_uA > 8000)
                warning_status[1] = 1'b1;

            // Temperature thresholds
            if (temperature_C > 50)
                fault_status[2] = 1'b1;
            else if (temperature_C > 40)
                warning_status[2] = 1'b1;

            // Battery thresholds
            if (battery_mV < 10500)
                fault_status[3] = 1'b1;
            else if (battery_mV < 11000)
                warning_status[3] = 1'b1;
            else if (battery_mV > 12600)
                fault_status[3] = 1'b1;
            else if (battery_mV > 12200)
                warning_status[3] = 1'b1;

        end
    end

    assign system_warning = |warning_status;
    assign system_fault   = |fault_status;

    always @(*) begin
        if (system_fault)
            system_status = 2'b10;
        else if (system_warning)
            system_status = 2'b01;
        else
            system_status = 2'b00;
    end

endmodule
