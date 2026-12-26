`include "uvm_macros.svh"

interface apb_if(input logic clk, input logic rst_n);
    logic psel = 0, penable = 0, pwrite = 0;
    logic [3:0] paddr = 0;
    logic [7:0] pwdata = 0;
    logic [7:0] prdata;
endinterface

interface adc_if;
    real vin0 = 0.0, vin1 = 0.0, vin2 = 0.0, vin3 = 0.0;
endinterface

package tadc_pkg;
    import uvm_pkg::*;

    class apb_item extends uvm_sequence_item;
        `uvm_object_utils(apb_item)
        bit write;
        bit [3:0] addr;
        bit [7:0] wdata;
        bit [7:0] rdata;
        function new(string name = "apb_item");
            super.new(name);
        endfunction
    endclass

    class apb_driver extends uvm_driver#(apb_item);
        `uvm_component_utils(apb_driver)
        virtual apb_if vif;
        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            if (!uvm_config_db#(virtual apb_if)::get(this, "", "vif", vif))
                `uvm_fatal("DRV", "no vif");
        endfunction
        task drive(apb_item t);
            @(posedge vif.clk);
            vif.psel <= 1; vif.penable <= 0; vif.pwrite <= t.write;
            vif.paddr <= t.addr; vif.pwdata <= t.wdata;
            @(posedge vif.clk);
            vif.penable <= 1;
            @(posedge vif.clk);
            t.rdata = vif.prdata;
            vif.psel <= 0; vif.penable <= 0;
        endtask
        task run_phase(uvm_phase phase);
            wait (vif.rst_n === 1'b1);
            forever begin
                seq_item_port.get_next_item(req);
                drive(req);
                seq_item_port.item_done();
            end
        endtask
    endclass

    class apb_monitor extends uvm_monitor;
        `uvm_component_utils(apb_monitor)
        virtual apb_if vif;
        uvm_analysis_port#(apb_item) ap;
        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            ap = new("ap", this);
            if (!uvm_config_db#(virtual apb_if)::get(this, "", "vif", vif))
                `uvm_fatal("MON", "no vif");
        endfunction
        task run_phase(uvm_phase phase);
            apb_item t;
            forever begin
                @(posedge vif.clk);
                if (vif.rst_n && vif.psel && vif.penable) begin
                    t = apb_item::type_id::create("t");
                    t.write = vif.pwrite;
                    t.addr = vif.paddr;
                    t.wdata = vif.pwdata;
                    t.rdata = vif.prdata;
                    ap.write(t);
                end
            end
        endtask
    endclass

    class apb_agent extends uvm_agent;
        `uvm_component_utils(apb_agent)
        apb_driver drv;
        apb_monitor mon;
        uvm_sequencer#(apb_item) sqr;
        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            mon = apb_monitor::type_id::create("mon", this);
            drv = apb_driver::type_id::create("drv", this);
            sqr = uvm_sequencer#(apb_item)::type_id::create("sqr", this);
        endfunction
        function void connect_phase(uvm_phase phase);
            drv.seq_item_port.connect(sqr.seq_item_export);
        endfunction
    endclass

    class tadc_scoreboard extends uvm_subscriber#(apb_item);
        `uvm_component_utils(tadc_scoreboard)
        virtual adc_if aif;
        bit [7:0] m [16];
        int q [$];
        int checks, errors;
        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            if (!uvm_config_db#(virtual adc_if)::get(this, "", "aif", aif))
                `uvm_fatal("SB", "no aif");
            m = '{8'h00, 8'h00, 8'hFF, 8'h80, 8'h00, 8'h00, 8'h04, 8'h00,
                  8'h00, 8'hFF, 8'h00, 8'h00, 8'h00, 8'h00, 8'h00, 8'hA8};
        endfunction
        function int expected(bit [1:0] ch);
            real v;
            int c;
            case (ch)
                2'd0: v = aif.vin0;
                2'd1: v = aif.vin1;
                2'd2: v = aif.vin2;
                default: v = aif.vin3;
            endcase
            c = int'($floor(v / 3.3 * 256.0));
            if (c < 0) c = 0;
            if (c > 255) c = 255;
            return c;
        endfunction
        function void check_eq(string n, bit [7:0] got, bit [7:0] exp);
            checks++;
            if (got !== exp) begin
                errors++;
                `uvm_error("SB", $sformatf("%s got %02h expected %02h", n, got, exp))
            end
        endfunction
        function void write(apb_item t);
            int e;
            if (t.write) begin
                case (t.addr)
                    4'h0: m[0] = t.wdata & 8'h03;
                    4'h1, 4'h2, 4'h3, 4'h6, 4'h7, 4'h8, 4'h9: m[t.addr] = t.wdata;
                    4'h5: begin
                        m[5] = t.wdata & 8'h3D;
                        if (t.wdata[1] && t.wdata[0] && q.size() < 8)
                            q.push_back(expected(t.wdata[5:4]));
                    end
                    4'hD: m[13] = t.wdata & 8'h3F;
                    default: ;
                endcase
            end else begin
                case (t.addr)
                    4'h0, 4'h1, 4'h2, 4'h3, 4'h5, 4'h6, 4'h7, 4'h8, 4'h9, 4'hD, 4'hF:
                        check_eq($sformatf("reg[%0h]", t.addr), t.rdata, m[t.addr]);
                    4'hA: begin
                        e = (q.size() > 0) ? q.pop_front() : 0;
                        check_eq("ADC_DATA", t.rdata, e[7:0]);
                    end
                    default: ;
                endcase
            end
        endfunction
        function void report_phase(uvm_phase phase);
            `uvm_info("SB", $sformatf("checks=%0d errors=%0d", checks, errors), UVM_NONE)
        endfunction
    endclass

    class tadc_env extends uvm_env;
        `uvm_component_utils(tadc_env)
        apb_agent agt;
        tadc_scoreboard sb;
        function new(string name, uvm_component parent);
            super.new(name, parent);
        endfunction
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            agt = apb_agent::type_id::create("agt", this);
            sb = tadc_scoreboard::type_id::create("sb", this);
        endfunction
        function void connect_phase(uvm_phase phase);
            agt.mon.ap.connect(sb.analysis_export);
        endfunction
    endclass

    class tadc_base_seq extends uvm_sequence#(apb_item);
        `uvm_object_utils(tadc_base_seq)
        function new(string name = "tadc_base_seq");
            super.new(name);
        endfunction
        task wr(bit [3:0] a, bit [7:0] d);
            apb_item t = apb_item::type_id::create("t");
            start_item(t);
            t.write = 1; t.addr = a; t.wdata = d;
            finish_item(t);
        endtask
        task rd(bit [3:0] a, output bit [7:0] d);
            apb_item t = apb_item::type_id::create("t");
            start_item(t);
            t.write = 0; t.addr = a; t.wdata = 0;
            finish_item(t);
            d = t.rdata;
        endtask
        task wait_level(int n);
            bit [7:0] s;
            repeat (300) begin
                rd(4'hC, s);
                if (s[3:0] == n) return;
            end
            `uvm_error("SEQ", $sformatf("timeout waiting level %0d", n))
        endtask
    endclass

    class tadc_reg_seq extends tadc_base_seq;
        `uvm_object_utils(tadc_reg_seq)
        function new(string name = "tadc_reg_seq");
            super.new(name);
        endfunction
        task body();
            bit [7:0] d;
            bit [3:0] ra [7] = '{4'h1, 4'h2, 4'h3, 4'h6, 4'h7, 4'h8, 4'h9};
            bit [7:0] pat [4] = '{8'h55, 8'hAA, 8'hFF, 8'h00};
            for (int a = 0; a < 16; a++) rd(a[3:0], d);
            foreach (ra[i])
                foreach (pat[j]) begin
                    wr(ra[i], pat[j]);
                    rd(ra[i], d);
                end
            wr(4'h0, 8'h02); rd(4'h0, d);
            wr(4'hD, 8'hFF); rd(4'hD, d);
            wr(4'h5, 8'h3C); rd(4'h5, d);
        endtask
    endclass

    class tadc_adc_seq extends tadc_base_seq;
        `uvm_object_utils(tadc_adc_seq)
        function new(string name = "tadc_adc_seq");
            super.new(name);
        endfunction
        task body();
            virtual adc_if aif;
            bit [7:0] d;
            real corner [6] = '{0.0, 0.5, 1.0, 2.5, 3.29, 3.5};
            if (!uvm_config_db#(virtual adc_if)::get(m_sequencer, "", "aif", aif))
                `uvm_fatal("SEQ", "no aif");
            aif.vin0 = 0.40; aif.vin1 = 1.111; aif.vin2 = 2.0; aif.vin3 = 3.0;
            wr(4'h6, 8'd3);
            wr(4'h7, 8'd0);
            for (int c = 0; c < 4; c++) begin
                wr(4'h5, {2'b00, c[1:0], 2'b00, 2'b11});
                wait_level(1);
                rd(4'hB, d);
                rd(4'hA, d);
            end
            foreach (corner[i]) begin
                aif.vin0 = corner[i];
                wr(4'h5, 8'h03);
                wait_level(1);
                rd(4'hA, d);
            end
            repeat (20) begin
                aif.vin1 = ($urandom_range(0, 3299) + 0.5) / 1000.0;
                wr(4'h5, 8'h13);
                wait_level(1);
                rd(4'hA, d);
            end
            for (int n = 1; n <= 3; n++) begin
                aif.vin0 = 0.3 * n;
                wr(4'h5, 8'h03);
                wait_level(n);
            end
            repeat (3) rd(4'hA, d);
            rd(4'hC, d);
        endtask
    endclass

    class tadc_base_test extends uvm_test;
        `uvm_component_utils(tadc_base_test)
        tadc_env env;
        function new(string name = "tadc_base_test", uvm_component parent = null);
            super.new(name, parent);
        endfunction
        function void build_phase(uvm_phase phase);
            super.build_phase(phase);
            env = tadc_env::type_id::create("env", this);
        endfunction
        virtual task run_seq();
        endtask
        task run_phase(uvm_phase phase);
            phase.raise_objection(this);
            run_seq();
            #200;
            phase.drop_objection(this);
        endtask
        function void report_phase(uvm_phase phase);
            uvm_report_server rs = uvm_report_server::get_server();
            if (rs.get_severity_count(UVM_ERROR) == 0 && rs.get_severity_count(UVM_FATAL) == 0)
                `uvm_info("TEST", "*** PASSED ***", UVM_NONE)
            else
                `uvm_info("TEST", "*** FAILED ***", UVM_NONE)
        endfunction
    endclass

    class tadc_reg_test extends tadc_base_test;
        `uvm_component_utils(tadc_reg_test)
        function new(string name = "tadc_reg_test", uvm_component parent = null);
            super.new(name, parent);
        endfunction
        task run_seq();
            tadc_reg_seq s = tadc_reg_seq::type_id::create("s");
            s.start(env.agt.sqr);
        endtask
    endclass

    class tadc_adc_test extends tadc_base_test;
        `uvm_component_utils(tadc_adc_test)
        function new(string name = "tadc_adc_test", uvm_component parent = null);
            super.new(name, parent);
        endfunction
        task run_seq();
            tadc_adc_seq s = tadc_adc_seq::type_id::create("s");
            s.start(env.agt.sqr);
        endtask
    endclass

    class tadc_all_test extends tadc_base_test;
        `uvm_component_utils(tadc_all_test)
        function new(string name = "tadc_all_test", uvm_component parent = null);
            super.new(name, parent);
        endfunction
        task run_seq();
            tadc_reg_seq s1 = tadc_reg_seq::type_id::create("s1");
            tadc_adc_seq s2 = tadc_adc_seq::type_id::create("s2");
            s1.start(env.agt.sqr);
            s2.start(env.agt.sqr);
        endtask
    endclass
endpackage

module tb_top;
    import uvm_pkg::*;
    import tadc_pkg::*;

    logic clk = 0;
    logic rst_n = 0;
    always #5 clk = ~clk;
    initial begin
        #50 rst_n = 1;
    end

    apb_if pif(clk, rst_n);
    adc_if aif();
    wire [7:0] dac;
    wire [1:0] ch;
    wire sample, cmp, irq, pwm;

    timer_adc8_top dut(
        .clk(clk), .rst_n(rst_n),
        .psel(pif.psel), .penable(pif.penable), .pwrite(pif.pwrite),
        .paddr(pif.paddr), .pwdata(pif.pwdata), .prdata(pif.prdata),
        .irq(irq), .pwm_out(pwm),
        .adc_sample(sample), .adc_ch(ch), .adc_dac(dac), .adc_cmp(cmp)
    );
    afe_model afe(
        .sample(sample), .ch(ch), .dac(dac),
        .vin0(aif.vin0), .vin1(aif.vin1), .vin2(aif.vin2), .vin3(aif.vin3),
        .cmp(cmp)
    );

    initial begin
        uvm_config_db#(virtual apb_if)::set(null, "*", "vif", pif);
        uvm_config_db#(virtual adc_if)::set(null, "*", "aif", aif);
        run_test();
    end
endmodule
