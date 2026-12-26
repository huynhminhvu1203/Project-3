module afe_model #(parameter real VREF = 3.3)(
    input sample, input [1:0] ch, input [7:0] dac,
    input real vin0, input real vin1, input real vin2, input real vin3,
    output cmp
);
    real vsel, vhold;
    always @* begin
        case (ch)
            2'd0: vsel = vin0;
            2'd1: vsel = vin1;
            2'd2: vsel = vin2;
            default: vsel = vin3;
        endcase
    end
    always @(sample or vsel) if (sample) vhold = vsel;
    assign cmp = (vhold >= (dac * VREF / 256.0));
endmodule
