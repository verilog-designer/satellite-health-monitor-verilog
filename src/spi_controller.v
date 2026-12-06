`timescale 1ns/1ps

//======================================================
// 1. SPI CONTROLLER
// Receives one 10-bit ADC sample, MSB first
//======================================================
module spi_controller #(
    parameter CLK_DIV = 4
)(
    input clk,
    input reset_n,
    input start,
    input adc_dout,

    output reg adc_cs,
    output reg adc_clk,
    output reg adc_din,

    output reg [9:0] data_out,
    output reg data_valid,
    output reg busy
);

    reg [15:0] div_count;
    reg [3:0] bit_count;
    reg [9:0] shift_reg;

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            adc_cs     <= 1'b1;
            adc_clk    <= 1'b0;
            adc_din    <= 1'b0;
            data_out   <= 10'd0;
            data_valid <= 1'b0;
            busy       <= 1'b0;
            div_count  <= 0;
            bit_count  <= 0;
            shift_reg  <= 10'd0;
        end
        else begin
            data_valid <= 1'b0;

            if (start && !busy) begin
                adc_cs    <= 1'b0;
                adc_clk   <= 1'b0;
                adc_din   <= 1'b0;
                busy      <= 1'b1;
                div_count <= 0;
                bit_count <= 0;
                shift_reg <= 10'd0;
            end
            else if (busy) begin
                if (div_count == CLK_DIV-1) begin
                    div_count <= 0;
                    adc_clk <= ~adc_clk;

                    // Sample ADC data on rising edge of SPI clock
                    if (adc_clk == 1'b0) begin
                        shift_reg <= {shift_reg[8:0], adc_dout};

                        if (bit_count == 9) begin
                            data_out <= {shift_reg[8:0], adc_dout};
                            data_valid <= 1'b1;
                            busy <= 1'b0;
                            adc_cs <= 1'b1;
                            adc_clk <= 1'b0;
                        end
                        else begin
                            bit_count <= bit_count + 1'b1;
                        end
                    end
                end
                else begin
                    div_count <= div_count + 1'b1;
                end
            end
        end
    end

endmodule
