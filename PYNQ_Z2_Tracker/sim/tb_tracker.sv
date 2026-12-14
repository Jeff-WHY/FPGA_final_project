`timescale 1ns/1ps
module tb_tracker;
    bit clk, start, s_axis_tvalid, s_axis_tlast;
    bit reset=1;
    logic [31:0] frame_id, s_axis_tdata;
    logic [23:0] rgb_min, rgb_max;
    logic [14:0] min_area;
    wire busy, done, frame_error, target_valid, s_axis_tready;
    wire [31:0] result_id;
    wire [31:0] processing_cycles, elapsed_cycles;
    wire [14:0] pixel_count;
    wire [7:0] center_x, center_y, x_min, y_min, x_max, y_max;
    wire [17:0] dominance=18'b0;
    wire [16:0] red_margin=17'b0;
    wire filter_enable=1'b0;
    tracker dut(.*);
    always #5 clk = ~clk;
    initial #5000000 $fatal(1,"Timeout");

    // Record post-edge values around the first frame's final transfer.
    always @(negedge clk) begin
        if (frame_id==1 && (dut.state!=1 || (dut.y==119 && dut.x>=158)))
            $display("TRACE ns=%0d state=%0d n=%0d sx=%0d sy=%0d q=%0d done=%b center=(%0d,%0d)",
                $time,dut.state,dut.n,dut.sx,dut.sy,dut.quotient,done,center_x,center_y);
    end

    task automatic run_frame(input integer id, input string label_text,
                             input integer length, minimum, input bit stalls);
        integer i, x, y, n, sx, sy, xl, yl, xh, yh, cx, cy, cycles, gaps;
        time t0, first_pixel;
        bit match_pixel, valid, malformed;
        logic [23:0] color;
        logic [31:0] rng;
        begin
            n=0; sx=0; sy=0; xl=160; yl=120; xh=0; yh=0; gaps=0; rng=32'h12345678;
            frame_id=id; min_area=minimum;
            rgb_min=24'hc00000; rgb_max=24'hff3030;
            if (id==11) begin rgb_min=24'h00c000; rgb_max=24'h30ff30; end
            start=1;
            @(posedge clk); t0=$time;
            @(negedge clk); start=0;
            if (busy!==1 || done!==0) $fatal(1,"Start failed");
            for (i=0;i<length;i=i+1) begin
                x=i%160; y=i/160;
                case (id)
                    1,2: match_pixel=(x>=10 && x<=19 && y>=20 && y<=29);
                    3: match_pixel=0;
                    4: match_pixel=1;
                    5,6: match_pixel=(i==19199);
                    7: match_pixel=(i==0 || i==19199 || i==159);
                    8: match_pixel=(i<2);
                    default: match_pixel=(x>=40 && x<60 && y>=30 && y<50);
                endcase
                color=match_pixel ? (id==11 ? 24'h00ff00 : 24'hff0000) : 0;
                if (id==8) case (i)
                    0: color=24'hc00000;
                    1: color=24'hff3030;
                    2: color=24'hbf0000;
                    3: color=24'hff3100;
                    4: color=24'hff0031;
                endcase
                if (id==2 && i==100) begin
                    rgb_min=0; rgb_max=0; frame_id=999; min_area=500;
                end
                rng=1664525*rng+1013904223;
                if (stalls && rng[31:30]==0) begin
                    gaps=gaps+1; s_axis_tvalid=0;
                    @(negedge clk);
                end
                s_axis_tdata={8'b0,color}; s_axis_tvalid=1; s_axis_tlast=(i==length-1);
                if (s_axis_tready!==1 || done!==0) $fatal(1,"Unexpected state at beat %0d",i);
                if (i==0) first_pixel=$time;
                @(negedge clk);
                if (match_pixel) begin
                    n=n+1; sx=sx+x; sy=sy+y;
                    if (x<xl) xl=x; if (x>xh) xh=x;
                    if (y<yl) yl=y; if (y>yh) yh=y;
                end
            end
            s_axis_tvalid=0; s_axis_tlast=0;
            while (!done) begin
                if (s_axis_tready!==0) $fatal(1,"Ready during calculation");
                @(negedge clk);
            end
            cycles=($time-t0)/10;
            if (elapsed_cycles!==cycles || processing_cycles!==($time-first_pixel)/10)
                $fatal(1,"Counter mismatch id=%0d processing=%0d elapsed=%0d",id,processing_cycles,elapsed_cycles);
            $display("COUNTERS id=%0d processing=%0d elapsed=%0d",id,processing_cycles,elapsed_cycles);
            malformed=(length!=19200);
            if (malformed) n=0;
            valid=(n>0 && n>=minimum);
            if (valid) begin cx=sx/n; cy=sy/n; end
            else begin cx=0; cy=0; xl=0; yl=0; xh=0; yh=0; end
            if (busy!==0 || result_id!==id || frame_error!==malformed || target_valid!==valid ||
                pixel_count!==n || center_x!==cx || center_y!==cy || x_min!==xl || y_min!==yl ||
                x_max!==xh || y_max!==yh || cycles!=length+gaps+(valid?18:2))
                $fatal(1,"Mismatch id=%0d n=%0d center=(%0d,%0d) cycles=%0d",id,pixel_count,center_x,center_y,cycles);
            $display("PASS %0d %s cycles=%0d gaps=%0d error=%b valid=%b n=%0d center=(%0d,%0d) box=(%0d,%0d)-(%0d,%0d)",
                result_id,label_text,cycles,gaps,frame_error,target_valid,pixel_count,center_x,center_y,x_min,y_min,x_max,y_max);
        end
    endtask

    initial begin
        repeat(3) @(negedge clk); reset=0;
        run_frame(1,"red rectangle",19200,1,0);
        run_frame(2,"stalls + config change",19200,100,1);
        run_frame(3,"empty",19200,0,0);
        run_frame(4,"full",19200,1,0);
        run_frame(5,"below minimum",19200,2,0);
        run_frame(6,"last pixel",19200,1,0);
        run_frame(7,"separate corners",19200,1,0);
        run_frame(8,"threshold limits",19200,1,0);
        run_frame(9,"short",10000,1,0);
        run_frame(10,"overlong",19205,1,0);
        start=1; @(negedge clk); start=0;
        s_axis_tvalid=1; repeat(10) @(negedge clk);
        reset=1; @(negedge clk);
        if ({busy,done,frame_error,target_valid,result_id,pixel_count,s_axis_tready,processing_cycles,elapsed_cycles} !== '0)
            $fatal(1,"Reset failed");
        $display("PASS mid-frame reset");
        reset=0; s_axis_tvalid=0;
        run_frame(11,"green after reset",19200,1,0);
        @(negedge clk); if (done!==0) $fatal(1,"Done pulse too long");
        $display("ALL TESTS PASSED");
        $finish;
    end
endmodule
