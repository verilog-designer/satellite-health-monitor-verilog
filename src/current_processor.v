`timescale 1ns/1ps
//======================================================
// 4. CURRENT PROCESSOR
// Assumed current-sensor scaling:
// 100 mV per 1 mA, using 3.3 V ADC reference
//======================================================
module current_processor(
    input [9:0] adc_value,
    output reg [31:0] current_uA
);

    reg [41:0] product;

    always @(*) begin
        product = {32'd0, adc_value} * 42'd3300000;
        current_uA = product / 42'd102300;
    end

endmodule
