`timescale 1ns/1ps
module voltage_processor(
    input [9:0] adc_value,
    output reg [15:0] voltage_mV
);

    always @(*) begin
        voltage_mV = (adc_value * 3300) / 1023;
    end

endmodule
