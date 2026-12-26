`timescale 1ns/1ps

module alu (
    input  wire [7:0] a,
    input  wire [7:0] b,
    input  wire [2:0] alu_op,
    output reg  [7:0] y,
    output reg        c,
    output wire       z
);

    localparam ALU_ADD   = 3'd0,
               ALU_SUB   = 3'd1,
               ALU_AND   = 3'd2,
               ALU_OR    = 3'd3,
               ALU_XOR   = 3'd4,
               ALU_SHL   = 3'd5,
               ALU_SHR   = 3'd6,
               ALU_PASSB = 3'd7;

    always @(*) begin

        c = 1'b0;

        case (alu_op)

            ALU_ADD  : {c, y} = {1'b0, a} + {1'b0, b};

            ALU_SUB  : {c, y} = {1'b0, a} - {1'b0, b};

            ALU_AND  : y = a & b;
            ALU_OR   : y = a | b;
            ALU_XOR  : y = a ^ b;

            ALU_SHL  : {c, y} = {a, 1'b0};

            ALU_SHR  : {y, c} = {1'b0, a};

            ALU_PASSB: y = b;

            default  : y = 8'h00;
        endcase
    end

    assign z = (y == 8'h00);

endmodule

