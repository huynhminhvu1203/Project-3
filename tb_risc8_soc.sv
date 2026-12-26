`timescale 1ns/1ps
module tb_risc8_soc;
    reg clk = 0, rst = 1;
    wire halted, irq, pwm_out, adc_sample, adc_cmp;
    wire [7:0] pc_out, adc_dac;
    wire [1:0] adc_ch;
    always #5 clk = ~clk;

    risc8_soc #(.IMEM_FILE("soc_demo.hex")) dut(
        .clk(clk), .rst(rst), .halted(halted), .pc_out(pc_out), .irq(irq),
        .pwm_out(pwm_out), .adc_sample(adc_sample), .adc_ch(adc_ch),
        .adc_dac(adc_dac), .adc_cmp(adc_cmp)
    );
    afe_model afe(
        .sample(adc_sample), .ch(adc_ch), .dac(adc_dac),
        .vin0(0.40), .vin1(1.111), .vin2(2.0), .vin3(3.0), .cmp(adc_cmp)
    );

    integer cycles = 0, pass = 0, total = 0, hi = 0, i, tf;
    reg irq_seen = 0;

    initial tf = $fopen("io_trace.csv", "w");
    always @(posedge clk) if (!rst && dut.io_cs)
        $fwrite(tf, "%0d,%0d,%h,%h,%h\n", cycles, dut.io_we, dut.io_addr, dut.io_wdata, dut.io_rdata);
    always @(posedge clk) if (irq) irq_seen = 1;

    task chk(input [7:0] a, input [7:0] exp, input [255:0] name);
        begin
            total = total + 1;
            if (dut.u_cpu.u_dmem.mem[a] === exp) begin
                pass = pass + 1;
                $display("PASS: MEM[%02h] = %02h %0s", a, exp, name);
            end else
                $display("FAIL: MEM[%02h] = %02h expected %02h %0s", a, dut.u_cpu.u_dmem.mem[a], exp, name);
        end
    endtask

    task flag(input ok, input [255:0] name);
        begin
            total = total + 1;
            if (ok) begin pass = pass + 1; $display("PASS: %0s", name); end
            else $display("FAIL: %0s", name);
        end
    endtask

    initial begin
        repeat (4) @(posedge clk);
        rst = 0;
        while (!halted && cycles < 20000) begin @(posedge clk); cycles = cycles + 1; end
        flag(halted, "CPU reached HLT");
        $display("CPU halted after %0d cycles", cycles);
        chk(8'h80, 8'hA8, "A: ID register");
        chk(8'h81, 8'h81, "B: ADC_RCH = valid, ch1");
        chk(8'h82, 8'h56, "B: ch1 code (1.111 V)");
        chk(8'h83, 8'h82, "C: ADC_RCH = valid, ch2");
        chk(8'h84, 8'h9B, "C: ch2 code (2.0 V), sample 1");
        chk(8'h85, 8'h82, "C: ADC_RCH = valid, ch2");
        chk(8'h86, 8'h9B, "C: ch2 code, sample 2");
        chk(8'h87, 8'h82, "C: ADC_RCH = valid, ch2");
        chk(8'h88, 8'h9B, "C: ch2 code, sample 3");
        chk(8'h89, 8'h82, "C: ADC_RCH = valid, ch2");
        chk(8'h8A, 8'h9B, "C: ch2 code, sample 4");
        chk(8'h8B, 8'h07, "C: IRQ_STAT = OVF|CMP|EOC");
        chk(8'h8C, 8'h03, "C: IRQ_STAT after W1C 0x04");
        chk(8'h8D, 8'h0C, "D: IRQ_STAT = EOC|WD");
        chk(8'h8E, 8'hE8, "D: ch3 code (3.0 V)");
        chk(8'h8F, 8'h1F, "F: 1st pop, ch0 code (0.40 V)");
        chk(8'h90, 8'h56, "F: 2nd pop, ch1 code (1.111 V)");
        chk(8'h91, 8'h10, "F: ADC_STAT = empty after 2 pops");
        flag(irq_seen, "irq pin went high in part D");
        flag(!irq, "irq pin cleared");
        for (i = 0; i < 100; i = i + 1) begin @(posedge clk); if (pwm_out) hi = hi + 1; end
        flag(hi == 30, "PWM high for 30 of 100 clocks");
        $fclose(tf);
        $display("--------------------------------------------------");
        if (pass == total) $display("*** SOC TEST PASSED *** (%0d checks)", total);
        else $display("*** SOC TEST FAILED *** (%0d of %0d)", pass, total);
        $display("--------------------------------------------------");
        $finish;
    end
endmodule