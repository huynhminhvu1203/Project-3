module sync_fifo #(parameter W = 10, parameter D = 8)(
    input clk, input rst_n, input push, input pop, input [W-1:0] din,
    output [W-1:0] dout, output full, output empty, output ovr, output [3:0] level
);
    reg [W-1:0] mem [0:D-1];
    reg [2:0] wp, rp;
    reg [3:0] cnt;
    wire do_push = push && !full;
    wire do_pop = pop && !empty;
    assign full = (cnt == D);
    assign empty = (cnt == 0);
    assign level = cnt;
    assign dout = mem[rp];
    assign ovr = push && full;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wp <= 0; rp <= 0; cnt <= 0;
        end else begin
            if (do_push) begin mem[wp] <= din; wp <= wp + 3'd1; end
            if (do_pop) rp <= rp + 3'd1;
            cnt <= cnt + {3'b0, do_push} - {3'b0, do_pop};
        end
    end
endmodule
