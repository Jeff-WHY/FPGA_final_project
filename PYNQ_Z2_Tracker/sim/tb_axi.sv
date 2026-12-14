`timescale 1ns/1ps
module tb_axi;
    bit aclk,aresetn,btn;
    bit [1:0] sw;
    wire [3:0] led;
    bit [11:0] s_axi_awaddr,s_axi_araddr;
    bit [2:0] s_axi_awprot,s_axi_arprot;
    bit [31:0] s_axi_wdata,s_axis_tdata;
    bit [3:0] s_axi_wstrb;
    bit s_axi_awvalid,s_axi_wvalid,s_axi_arvalid,s_axi_rready,s_axi_bready;
    bit s_axis_tvalid,s_axis_tlast;
    wire s_axi_awready,s_axi_wready,s_axi_arready,s_axi_rvalid,s_axi_bvalid,s_axis_tready;
    wire [1:0] s_axi_bresp,s_axi_rresp;
    wire [31:0] s_axi_rdata;
    tracker_axi #(.DEBOUNCE_BITS(3)) dut(.*);
    always #5 aclk=~aclk;
    initial #3000000 $fatal(1,"timeout");
    task automatic tick; @(negedge aclk); endtask
    task automatic wr(input int a,d, input int mask=15, input int resp=0);
        s_axi_awaddr=a; s_axi_wdata=d; s_axi_wstrb=mask;
        // Alternating order, response backpressure.
        fork
            begin if(a[2]) repeat(2) tick(); s_axi_awvalid=1; do tick(); while(!s_axi_awready && !dut.have_addr); s_axi_awvalid=0; end
            begin if(!a[2]) repeat(2) tick(); s_axi_wvalid=1; do tick(); while(!s_axi_wready && !dut.have_data); s_axi_wvalid=0; end
        join
        repeat(3) begin tick(); if(s_axi_bvalid!==1 || s_axi_bresp!==resp) $fatal(1,"write %h failed",a); end
        s_axi_bready=1; tick(); s_axi_bready=0;
    endtask
    task automatic rd(input int a,d, input int resp=0);
        s_axi_araddr=a; s_axi_arvalid=1; tick(); s_axi_arvalid=0;
        repeat(3) begin
            if(s_axi_rvalid!==1 || s_axi_rresp!==resp || s_axi_rdata!==d)
                $fatal(1,"read %h got %h expected %h",a,s_axi_rdata,d);
            tick();
        end
        s_axi_rready=1; tick(); s_axi_rready=0;
    endtask
    logic [23:0] scene [0:19199];
    logic [31:0] expected [0:2];
    integer i,k;
    // Independent timing reference. Sample START on acceptance, then count
    // elapsed time up to the first falling edge before a valid pixel.
    time started;
    integer wait_cycles, previous_elapsed;
    always @(posedge aclk) if (dut.start) started = $time;
    task automatic check_cycles(input integer work);
        rd('h40,work);
        rd('h44,work+wait_cycles);
        previous_elapsed=work+wait_cycles;
        $display("PASS cycle registers processing=%0d initial_wait=%0d elapsed=%0d",work,wait_cycles,previous_elapsed);
    endtask
    initial begin
        $readmemh("scene.hex",scene);
        $readmemh("expected.hex",expected);
        repeat(4) tick(); aresetn=1; tick();
        rd(4,0); rd(12,1); rd('h20,'hc00000); rd('h24,'hff3030);
        wr(8,'h12345678); wr(8,'hcd,1); rd(8,'h123456cd);
        wr('h40,1,15,2); wr('h44,1,15,2); rd('h40,0); rd('h44,0); rd('h48,0); rd('h4c,0); rd('h50,'h434f4c32); rd('h54,0); rd('h58,0);rd('h5c,0,2);
        $display("PASS split AW/W, response stalls, byte strobes, illegal addresses");
        for(k=0;k<4;k++) begin
            sw=k; repeat(4) tick(); wr(8,k); wr(0,1); wr(0,1,15,2);
            if(led!==1) $fatal(1,"busy");
            // While the new frame waits, read the previous completed pair.
            if (k!=0) begin rd('h40,19218); rd('h44,previous_elapsed); end
            wait_cycles=($time-started)/10;
            s_axis_tvalid=1;
            for(i=0;i<19200;i++) begin
                if(i==500) sw=(k+1)%4;
                if(k==3 && i==501) begin
                    s_axis_tvalid=0; repeat(17) tick(); s_axis_tvalid=1;
                end
                if(!s_axis_tready) $fatal(1,"stall");
                s_axis_tdata=0;
                if(i%160>=10 && i%160<20 && i/160>=20 && i/160<30)
                    case(k) 0:s_axis_tdata='hff0000; 1:s_axis_tdata='h00ff00;
                        2:s_axis_tdata='h0000ff; 3:s_axis_tdata='hffff00; endcase
                s_axis_tlast=(i==19199); tick();
            end
            s_axis_tvalid=0; s_axis_tlast=0; repeat(30) tick();
            if(led!==6) $fatal(1,"valid");
            rd(4,6+(k<<4)+(((k+1)%4)<<6)); rd(16,k); rd(20,100); rd(24,'h180e); rd(28,'h1d13140a);
            check_cycles(k==3 ? 19235 : 19218);
            $display("PASS preset %0d rectangle, busy-start rejection, switch latch, ID, sticky done and LEDs",k);
        end
        wr(0,2); if(led!==0) $fatal(1,"ack");
        rd('h40,19235); rd('h44,previous_elapsed);
        wr(0,1); wait_cycles=($time-started)/10;
        s_axis_tlast=1; s_axis_tvalid=1; tick(); s_axis_tlast=0; s_axis_tvalid=0;
        repeat(6) tick(); if(led!==10) $fatal(1,"error LED"); rd(4,10);
        check_cycles(3);
        btn=1; repeat(2) tick(); btn=0; repeat(5) tick(); if(led!==10) $fatal(1,"button bounce");
        btn=1; repeat(12) tick(); btn=0; rd(4,0);
        rd('h40,0); rd('h44,0);
        $display("PASS ACK, early TLAST, error LED, button debounce and reset");
        wr('h20,'h8c220d); wr('h24,'haf381f); wr(8,42); wr(12,20); wr(0,1);
        wait_cycles=($time-started)/10;
        s_axis_tvalid=1;
        for(i=0;i<19200;i++) begin
            s_axis_tdata=scene[i]; s_axis_tlast=(i==19199);
            if (s_axis_tready!==1) $fatal(1,"camera stall"); tick();
        end
        s_axis_tvalid=0; s_axis_tlast=0; repeat(25) tick();
        rd(4,6); rd(16,42); rd(20,expected[0]); rd(24,expected[1]); rd(28,expected[2]);
        check_cycles(19218);
        $display("PASS camera ID 42 n=%0d center=(%0d,%0d) box=(%0d,%0d)-(%0d,%0d)",dut.count,dut.cx,dut.cy,dut.x0,dut.y0,dut.x1,dut.y1);
        // Test independent margin registers, exact equality, overflow and latch at START.
        wr(12,1);
        for(k=1;k<=2;k++) begin
            sw=k; wr(32+8*k,0); wr(36+8*k,'hffffff);
            wr('h44+4*k,k==1 ? 'h12010 : 'h18226);
            rd('h44+4*k,k==1 ? 'h12010 : 'h18226);
            wr(0,1);
            wr('h44+4*k,0); // change applies to next frame only
            s_axis_tvalid=1;
            for(i=0;i<19200;i++) begin
                case(i)
                  0: s_axis_tdata=k==1 ? 'h608070 : 'h46a2c8;
                  1: s_axis_tdata=k==1 ? 'h618070 : 'h47a2c8;
                  2: s_axis_tdata=k==1 ? 'h608071 : 'h46a3c8;
                  3: s_axis_tdata='hffffff;
                  default: s_axis_tdata='h808080;
                endcase
                s_axis_tlast=(i==19199); tick();
            end
            s_axis_tvalid=0; s_axis_tlast=0; repeat(30) tick();
            rd(20,1); rd(24,0); rd(28,0);
            $display("PASS dominance preset %0d equality, near misses, overflow and config latch",k);
        end
        // Red noise filter: check clipped edges, stalls, deferred last pixel
        // processing, frame isolation and configuration latched at START.
        sw=0; wr('h20,0); wr('h24,'hffffff); wr('h58,'h1504e); rd('h58,'h1504e);
        for (k=0; k<4; k++) begin
            wr('h54,1); rd('h54,1); wr(0,1); wr('h54,0);
            s_axis_tvalid=1;
            for(i=0;i<19200;i++) begin
                if(i==161 || i==19040) begin
                    s_axis_tvalid=0; repeat(3) tick(); s_axis_tvalid=1;
                end
                if(s_axis_tready!==1) $fatal(1,"stall in filtered scan");
                case(k)
                    0: s_axis_tdata='hc8787a;
                    // A pair at either end of consecutive rows must not join.
                    1: s_axis_tdata=((i%160==159 || i%160==0) && i/160<4) ? 'hff0000 : 0;
                    2: s_axis_tdata=((i%160>=150 && i/160>=110) || i==0 || i==1 || i==201) ? 'hff0000 : 0;
                    3: s_axis_tdata=i<9600 ? 'hc8797a : 'hffffff;
                endcase
                s_axis_tlast=(i==19199); tick();
            end
            s_axis_tvalid=0; s_axis_tlast=0;
            if(s_axis_tready!==0) $fatal(1,"input enabled in drain");
            repeat(190) tick();
            if(k==0) begin rd(20,18644);rd(24,'h3b4f);rd(28,'h769e0101); end
            else if(k==2) begin rd(20,64);rd(24,'h729a);rd(28,'h769e6f97); end
            else begin rd(20,0);rd(24,0);rd(28,0); end
            rd(64,(k==0 || k==2) ? 19386 : 19370);
            $display("PASS filtered frame %0d n=%0d cycles=%0d",k,dut.count,dut.processing_cycles);
        end
        $display("AXI TESTS PASSED"); $finish;
    end
endmodule
