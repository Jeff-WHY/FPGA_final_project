`timescale 1ns/1ps
// Generated AXI DMA + AXIS FIFO + tracker wrapper. Stand-ins for PS MMIO and DDR.
module tb_dma_path;
    bit clk, resetn;
    always #5 clk = !clk;
    initial #10000000 $fatal(1,"DMA path timeout");
    bit dma_select, awvalid, wvalid, bready, arvalid, rready;
    bit [11:0] addr;
    bit [31:0] data;
    wire daw,dw,db,dar,dr,taw,tw,tb,tar,tr;
    wire [1:0] dbresp,drresp,tbresp,trresp;
`ifdef MAPPED
    // The exported cell omits the constant low bits. Weak defaults only
    // resolve Z. An actively driven 1 or X still fails the response checks.
    pulldown (tbresp[0]);
    pulldown (trresp[0]);
`endif
    wire [31:0] drdata,trdata;
    wire [31:0] memaddr, dma_data, fifo_data;
    wire [7:0] len;
    wire [2:0] size;
    wire [1:0] burst;
    wire req, accept, dv,dy,dl,fv,fy,fl;
    wire [3:0] dk,fk,led;
    integer remaining, index, frame, received, issued, bursts;
    localparam BASE=32'h01000000;
    function automatic [31:0] pixel(input integer i);
        if (frame==1 && i%160>=10 && i%160<=19 && i/160>=20 && i/160<=29) pixel=32'h00ff0000;
        else pixel={8'h00,8'h00,i[15:0]}; // non-red ramp detects reordering
    endfunction
    system_dma_0 dma(
        .s_axi_lite_aclk(clk),.m_axi_mm2s_aclk(clk),.axi_resetn(resetn),
        .s_axi_lite_awaddr(addr[9:0]),.s_axi_lite_awvalid(awvalid && dma_select),.s_axi_lite_awready(daw),
        .s_axi_lite_wdata(data),.s_axi_lite_wvalid(wvalid && dma_select),.s_axi_lite_wready(dw),
        .s_axi_lite_bvalid(db),.s_axi_lite_bready(bready && dma_select),.s_axi_lite_bresp(dbresp),
        .s_axi_lite_araddr(addr[9:0]),.s_axi_lite_arvalid(arvalid && dma_select),.s_axi_lite_arready(dar),
        .s_axi_lite_rdata(drdata),.s_axi_lite_rresp(drresp),.s_axi_lite_rvalid(dr),.s_axi_lite_rready(rready && dma_select),
        .m_axi_mm2s_araddr(memaddr),.m_axi_mm2s_arlen(len),.m_axi_mm2s_arsize(size),.m_axi_mm2s_arburst(burst),
        .m_axi_mm2s_arvalid(req),.m_axi_mm2s_arready(remaining==0),
        .m_axi_mm2s_rdata(pixel(index)),.m_axi_mm2s_rvalid(remaining>0),.m_axi_mm2s_rresp(2'b00),
        .m_axi_mm2s_rready(accept),.m_axi_mm2s_rlast(remaining==1),
        .m_axis_mm2s_tdata(dma_data),.m_axis_mm2s_tvalid(dv),.m_axis_mm2s_tready(dy),
        .m_axis_mm2s_tkeep(dk),.m_axis_mm2s_tlast(dl));
    system_fifo_0 fifo(.s_axis_aclk(clk),.s_axis_aresetn(resetn),
        .s_axis_tdata(dma_data),.s_axis_tvalid(dv),.s_axis_tready(dy),.s_axis_tkeep(dk),.s_axis_tlast(dl),
        .m_axis_tdata(fifo_data),.m_axis_tvalid(fv),.m_axis_tready(fy),.m_axis_tkeep(fk),.m_axis_tlast(fl));
`ifdef MAPPED
    system_tracker_0_0
`else
    tracker_axi
`endif
    dut(.aclk(clk),.aresetn(resetn),.sw(2'b00),.btn(1'b0),.led(led),
        .s_axi_awaddr(addr),.s_axi_awprot(3'b0),.s_axi_awvalid(awvalid && !dma_select),.s_axi_awready(taw),
        .s_axi_wdata(data),.s_axi_wstrb(4'hf),.s_axi_wvalid(wvalid && !dma_select),.s_axi_wready(tw),
        .s_axi_bvalid(tb),.s_axi_bready(bready && !dma_select),.s_axi_bresp(tbresp),
        .s_axi_araddr(addr),.s_axi_arprot(3'b0),.s_axi_arvalid(arvalid && !dma_select),.s_axi_arready(tar),
        .s_axi_rdata(trdata),.s_axi_rresp(trresp),.s_axi_rvalid(tr),.s_axi_rready(rready && !dma_select),
        .s_axis_tvalid(fv),.s_axis_tready(fy),.s_axis_tdata(fifo_data),.s_axis_tlast(fl));

    // Model one outstanding read burst. Check both ends of the FIFO independently.
    always @(posedge clk) if (resetn) begin
        if (remaining==0 && req) begin
            if (memaddr!==BASE+4*index || size!==2 || burst!==1 || index+len+1>19200)
                $fatal(1,"Bad read burst %h %d",memaddr,len);
            remaining<=len+1; bursts<=bursts+1;
        end else if (remaining>0 && accept) begin
            index<=index+1; remaining<=remaining-1;
        end
        if (dv && dy) begin
            if (dma_data!==pixel(issued) || dk!==15 || dl!==(issued==19199)) $fatal(1,"DMA beat %d",issued);
            issued<=issued+1;
        end
        if (fv && fy) begin
            if (fifo_data!==pixel(received) || fk!==15 || fl!==(received==19199)) $fatal(1,"FIFO beat %d",received);
            received<=received+1;
        end
    end
    task automatic write_reg(input bit sel,input int offset,value);
        dma_select=sel; addr=offset; data=value; awvalid=1; wvalid=1;
        fork
            begin do @(posedge clk); while ((sel?daw:taw)!==1); @(negedge clk); awvalid=0; end
            begin do @(posedge clk); while ((sel?dw:tw)!==1); @(negedge clk); wvalid=0; end
        join
        bready=1; do @(posedge clk); while ((sel?db:tb)!==1);
        if ((sel?dbresp:tbresp)!==0) $fatal(1,"AXI write %h",offset);
        @(negedge clk); bready=0;
    endtask
    task automatic read_reg(input bit sel,input int offset,output reg [31:0] result);
        dma_select=sel; addr=offset; arvalid=1;
        do @(posedge clk); while ((sel?dar:tar)!==1);
        @(negedge clk); arvalid=0; rready=1;
        do @(posedge clk); while ((sel?dr:tr)!==1);
        if ((sel?drresp:trresp)!==0) $fatal(1,"AXI read %h",offset);
        result=sel?drdata:trdata;
        @(negedge clk); rready=0;
    endtask
    reg [31:0] status,id,n,center,boxval,work,elapsed;
    initial begin
        remaining=0; repeat(20) @(negedge clk); resetn=1; repeat(40) @(negedge clk);
        write_reg(1,0,1); // MM2S run
        for (frame=1;frame<=2;frame=frame+1) begin
            received=0; issued=0; bursts=0; index=0;
            write_reg(0,8,frame); write_reg(0,0,1);
            write_reg(1,'h18,BASE); write_reg(1,'h28,76800);
            wait(led[1]===1); repeat(40) @(negedge clk);
            read_reg(1,4,status);
            if ((status & 'h73)!==2) $fatal(1,"DMA not idle or failed %h",status);
            read_reg(0,4,status); read_reg(0,16,id); read_reg(0,20,n); read_reg(0,24,center);
            read_reg(0,28,boxval); read_reg(0,64,work); read_reg(0,68,elapsed);
            if (index!==19200 || issued!==19200 || received!==19200 || id!==frame ||
                status!==(frame==1?6:2) || n!==(frame==1?100:0) || center!==(frame==1?'h180e:0) ||
                boxval!==(frame==1?'h1d13140a:0) || work<(frame==1?19218:19202) || elapsed<work ||
                $isunknown({work,elapsed})) $fatal(1,"DMA path mismatch id=%d status=%h n=%d",id,status,n);
            $display("PASS frame=%0d bursts=%0d words=%0d status=%h count=%0d center=%h box=%h processing=%0d elapsed=%0d",id,bursts,received,status,n,center,boxval,work,elapsed);
            write_reg(0,0,2);
        end
        $display("DMA FIFO TESTS PASSED"); $finish;
    end
endmodule
