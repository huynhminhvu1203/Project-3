module timer8(
    input clk, input rst_n, input en,
    input [7:0] presc, input [7:0] load, input [7:0] cmp,
    output reg [7:0] cnt,
    output ovf, output cmp_pulse, output pwm
);
    reg [7:0] pc;
    wire tick = en && (pc == presc);
    assign ovf = tick && (cnt == load);
    assign cmp_pulse = tick && (cnt == cmp);
    assign pwm = en && (cnt < cmp);
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n || !en) begin
            pc <= 8'd0;
            cnt <= 8'd0;
        end else begin
            pc <= tick ? 8'd0 : pc + 8'd1;
            if (tick) cnt <= ovf ? 8'd0 : cnt + 8'd1;
        end
    end
endmodule
