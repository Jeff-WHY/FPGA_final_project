`timescale 1ns/1ps
module tb_camera_marker;
  bit clk, resetn, valid, ready, sof, eol;
  logic [23:0] data;
  wire [23:0] result;
  wire accepted, ov, os, ol;
  wire [2:0] keep, strb;
  always #5 clk = ~clk;
  camera_marker dut(clk,resetn,data,3'b111,3'b111,valid,sof,eol,accepted,
                    result,keep,strb,ov,os,ol,ready);
  initial begin
    repeat (2) @(negedge clk);
    resetn=1;
    for (int frame=0; frame<2; frame++)
      for (int y=0; y<10; y++)
        for (int x=0; x<32; x++) begin
          valid=1; sof=(x==0 && y==0); eol=(x==31); data=24'h123456+x+y;
          do begin
            ready=$urandom_range(0,1);
            #1;
            if (result !== ((x<16 && y<8) ? 24'hffffff : data) ||
                {accepted,ov,os,ol,keep,strb} !== {ready,valid,sof,eol,6'h3f})
              $fatal(1,"pixel mismatch at %0d,%0d",x,y);
            @(negedge clk);
          end while (!ready);
        end
    $display("PASS: two frames with backpressure"); $finish;
  end
endmodule
