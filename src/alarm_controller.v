`timescale 1ns / 1ps
//======================================================
// 8. ALARM CONTROLLER
//======================================================
module alarm_controller(
    input clk,
    input reset_n,
    input system_fault,
    output reg alarm
);

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n)
            alarm <= 1'b0;
        else
            alarm <= system_fault;
    end

endmodule
