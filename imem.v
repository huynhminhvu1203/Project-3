`timescale 1ns/1ps

module imem #(
    parameter INIT_FILE = ""
) (
    input  wire [7:0]  addr,
    output wire [15:0] instr
);

    reg [15:0] rom [0:255];
    integer i;

    initial begin
        for (i = 0; i < 256; i = i + 1) rom[i] = 16'h0000;
        if (INIT_FILE != "") begin
            $readmemh(INIT_FILE, rom, 0, 255);
        end else begin

        rom[8'h00] = 16'h8A10;
        rom[8'h01] = 16'h9A01;
        rom[8'h02] = 16'h1D68;
        rom[8'h03] = 16'h0000;
        rom[8'h04] = 16'h1FA8;
        rom[8'h05] = 16'h8C33;
        rom[8'h06] = 16'h5FF0;
        rom[8'h07] = 16'h8205;
        rom[8'h08] = 16'h8400;
        rom[8'h09] = 16'h1488;
        rom[8'h0A] = 16'h8601;
        rom[8'h0B] = 16'h2258;
        rom[8'h0C] = 16'hE009;
        rom[8'h0D] = 16'hD010;
        rom[8'h0E] = 16'h8EFF;
        rom[8'h0F] = 16'h8CEE;
        rom[8'h10] = 16'h8C33;
        rom[8'h11] = 16'h6D80;
        rom[8'h12] = 16'h8820;
        rom[8'h13] = 16'hB500;
        rom[8'h14] = 16'hAB00;
        rom[8'h15] = 16'h9AF0;
        rom[8'h16] = 16'h9A01;
        rom[8'h17] = 16'hE019;
        rom[8'h18] = 16'hC01B;
        rom[8'h19] = 16'h8EAA;
        rom[8'h1A] = 16'h8EBB;
        rom[8'h1B] = 16'hF000;

        end
    end

    assign instr = rom[addr];

endmodule

