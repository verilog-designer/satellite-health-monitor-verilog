`timescale 1ns / 1ps
//======================================================
// 6. BATTERY PROCESSOR
// Assumed voltage divider ratio = 4:1
//======================================================
module battery_processor(
    input [9:0] adc_value,
    output reg [15:0] battery_mV
);

    always @(*) begin
        battery_mV = ((adc_value * 3300) / 1023) * 4;
    end

endmodule

