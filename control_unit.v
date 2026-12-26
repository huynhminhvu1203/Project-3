`timescale 1ns/1ps

module control_unit (
    input  wire [3:0] opcode,
    output reg  [2:0] alu_op,
    output reg        alu_src_imm,
    output reg        ra_is_rd,
    output reg        rb_is_rd,
    output reg        uses_a,
    output reg        uses_b,
    output reg        reg_we,
    output reg        mem_to_reg,
    output reg        mem_we,
    output reg        flag_we,
    output reg        jump,
    output reg        br_z,
    output reg        br_nz,
    output reg        halt
);

    localparam NOP=4'h0, ADD=4'h1, SUB=4'h2, AND=4'h3, OR =4'h4, XOR=4'h5,
               SHL=4'h6, SHR=4'h7, LDI=4'h8, ADDI=4'h9, LD=4'hA, ST=4'hB,
               JMP=4'hC, BZ =4'hD, BNZ=4'hE, HLT=4'hF;

    always @(*) begin

        alu_op = 3'd0; alu_src_imm = 0; ra_is_rd = 0; rb_is_rd = 0;
        uses_a = 0; uses_b = 0;
        reg_we = 0; mem_to_reg = 0; mem_we = 0; flag_we = 0;
        jump = 0; br_z = 0; br_nz = 0; halt = 0;

        case (opcode)

            ADD : begin alu_op = 3'd0; uses_a = 1; uses_b = 1; reg_we = 1; flag_we = 1; end
            SUB : begin alu_op = 3'd1; uses_a = 1; uses_b = 1; reg_we = 1; flag_we = 1; end
            AND : begin alu_op = 3'd2; uses_a = 1; uses_b = 1; reg_we = 1; flag_we = 1; end
            OR  : begin alu_op = 3'd3; uses_a = 1; uses_b = 1; reg_we = 1; flag_we = 1; end
            XOR : begin alu_op = 3'd4; uses_a = 1; uses_b = 1; reg_we = 1; flag_we = 1; end

            SHL : begin alu_op = 3'd5; uses_a = 1; reg_we = 1; flag_we = 1; end
            SHR : begin alu_op = 3'd6; uses_a = 1; reg_we = 1; flag_we = 1; end

            LDI : begin alu_op = 3'd7; alu_src_imm = 1; reg_we = 1; end

            ADDI: begin alu_op = 3'd0; alu_src_imm = 1; ra_is_rd = 1; uses_a = 1;
                        reg_we = 1; flag_we = 1; end

            LD  : begin uses_a = 1; reg_we = 1; mem_to_reg = 1; end

            ST  : begin uses_a = 1; uses_b = 1; rb_is_rd = 1; mem_we = 1; end

            JMP : jump  = 1;
            BZ  : br_z  = 1;
            BNZ : br_nz = 1;

            HLT : halt  = 1;
            NOP : ;
            default: ;
        endcase
    end

endmodule

