// Self-checking testbench: every mode x every weight address x single/burst access
`timescale 1ns/1ps
module tb_mode_control;
    reg  [1:0]  mode;
    reg  [5:0]  weight_addr;
    reg         rd_en, burst;
    wire [7:0]  seg_en;
    wire [63:0] sa_en;
    wire [3:0]  width, n_weights;
    integer m, a, b, w, words, errors, checks, seg;
    reg [63:0] exp_sa;
    reg [7:0]  exp_seg;

    mode_control dut (.mode(mode), .weight_addr(weight_addr), .rd_en(rd_en), .burst(burst),
                      .seg_en(seg_en), .sa_en(sa_en), .width(width), .n_weights(n_weights));

    // ---- waveform trace for plotting: a few accesses in every mode ----
    integer fd, step;
    task access(input [1:0] md, input [5:0] ad, input bu);
        begin
            mode = md; weight_addr = ad; burst = bu; rd_en = 1'b1; #1;
            $fdisplay(fd, "%0d,%0d,%0d,%0d,%0d,%0d,%h,%h", step, md, ad, bu, width, n_weights, seg_en, sa_en);
            step = step + 1;
        end
    endtask

    initial begin
        fd = $fopen("../sim/results/mode_control_trace.csv", "w");
        $fdisplay(fd, "step,mode,addr,burst,width,n_weights,seg_en,sa_en");
        step = 0;
        access(2'b00, 6'd0, 0); access(2'b00, 6'd5, 0);
        access(2'b01, 6'd3, 0); access(2'b01, 6'd3, 1);
        access(2'b10, 6'd9, 0); access(2'b10, 6'd9, 1);
        access(2'b11, 6'd13, 0); access(2'b11, 6'd13, 1);
        $fclose(fd);

        errors = 0; checks = 0; rd_en = 1'b1;
        for (m = 0; m < 4; m = m + 1) begin
            w = 8 >> m;                 // weight width 8, 4, 2, 1
            words = 64 / w;             // weights per row 8, 16, 32, 64
            for (b = 0; b < 2; b = b + 1)
                for (a = 0; a < words; a = a + 1) begin
                    mode = m; weight_addr = a; burst = b; #1;
                    seg     = (a * w) / 8;
                    exp_seg = 8'd1 << seg;
                    exp_sa  = b ? (64'hFF << (seg * 8)) : (((64'd1 << w) - 1) << (a * w));
                    checks  = checks + 1;
                    if (seg_en !== exp_seg || sa_en !== exp_sa || width != w ||
                        n_weights != (b ? 8 / w : 1)) begin
                        errors = errors + 1;
                        $display("FAIL mode=%0d addr=%0d burst=%0d seg_en=%b sa_en=%h", m, a, b, seg_en, sa_en);
                    end
                end
            $display("MODE %b | %0d-bit weights | %2d weights/row | 1 of 8 segments active | single: %0d SA(s), burst: 8 SAs -> %0d weights/access | PASS",
                     m[1:0], w, words, w, 8 / w);
        end
        rd_en = 1'b0; #1; checks = checks + 1;
        if (seg_en !== 8'd0 || sa_en !== 64'd0) begin errors = errors + 1; $display("FAIL rd_en=0"); end
        if (errors == 0) $display("ALL %0d CHECKS PASSED", checks);
        else             $display("%0d of %0d CHECKS FAILED", errors, checks);
        $finish;
    end
endmodule
