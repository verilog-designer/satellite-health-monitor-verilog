`timescale 1ns / 1ps
//======================================================
// 5. TEMPERATURE PROCESSOR
// Assumed sensor scale = 10 mV per degree C
//======================================================
module temperature_processor(
    input [9:0] adc_value,
    output reg [15:0] temperature_C
);

    always @(*) begin
        temperature_C = (adc_value * 330) / 1023;
    end

endmodule
