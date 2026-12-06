`timescale 1ns/1ps
//======================================================
// 2. ADC CONTROLLER
// Reads four channels sequentially:
// 0 = Voltage, 1 = Current,
// 2 = Temperature, 3 = Battery
//======================================================
module adc_controller(
    input clk,
    input reset_n,
    input [9:0] spi_data,
    input spi_done,
    input spi_busy,

    output reg spi_start,
    output reg [1:0] channel,
    output reg [9:0] adc_voltage,
    output reg [9:0] adc_current,
    output reg [9:0] adc_temperature,
    output reg [9:0] adc_battery,
    output reg channel_data_valid
);

    localparam IDLE  = 2'd0;
    localparam WAIT  = 2'd1;
    localparam STORE = 2'd2;

    reg [1:0] state;

    always @(posedge clk or negedge reset_n) begin
        if (!reset_n) begin
            state <= IDLE;
            channel <= 0;
            spi_start <= 0;
            channel_data_valid <= 0;

            adc_voltage <= 0;
            adc_current <= 0;
            adc_temperature <= 0;
            adc_battery <= 0;
        end
        else begin
            spi_start <= 0;
            channel_data_valid <= 0;

            case (state)

                IDLE: begin
                    if (!spi_busy) begin
                        spi_start <= 1;
                        state <= WAIT;
                    end
                end

                WAIT: begin
                    if (spi_done)
                        state <= STORE;
                end

                STORE: begin
                    case (channel)
                        2'd0: adc_voltage <= spi_data;
                        2'd1: adc_current <= spi_data;
                        2'd2: adc_temperature <= spi_data;
                        2'd3: adc_battery <= spi_data;
                    endcase

                    channel_data_valid <= 1;

                    if (channel == 3)
                        channel <= 0;
                    else
                        channel <= channel + 1'b1;

                    state <= IDLE;
                end

                default: state <= IDLE;

            endcase
        end
    end

endmodule
