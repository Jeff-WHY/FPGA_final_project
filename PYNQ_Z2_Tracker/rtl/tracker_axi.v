`timescale 1ns/1ps
// Single outstanding AXI4-Lite transaction per direction. All logic uses FCLK0.
module tracker_axi #(parameter DEBOUNCE_BITS=20) (
    (* X_INTERFACE_INFO="xilinx.com:signal:clock:1.0 aclk CLK", X_INTERFACE_PARAMETER="ASSOCIATED_BUSIF S_AXI:S_AXIS, ASSOCIATED_RESET aresetn" *) input wire aclk,
    (* X_INTERFACE_INFO="xilinx.com:signal:reset:1.0 aresetn RST", X_INTERFACE_PARAMETER="POLARITY ACTIVE_LOW" *) input wire aresetn,
    input wire [1:0] sw, input wire btn, output wire [3:0] led,
    input wire [11:0] s_axi_awaddr, input wire [2:0] s_axi_awprot,
    input wire s_axi_awvalid, output wire s_axi_awready,
    input wire [31:0] s_axi_wdata, input wire [3:0] s_axi_wstrb,
    input wire s_axi_wvalid, output wire s_axi_wready,
    output reg [1:0] s_axi_bresp, output reg s_axi_bvalid, input wire s_axi_bready,
    input wire [11:0] s_axi_araddr, input wire [2:0] s_axi_arprot,
    input wire s_axi_arvalid, output wire s_axi_arready,
    output reg [31:0] s_axi_rdata, output reg [1:0] s_axi_rresp,
    output reg s_axi_rvalid, input wire s_axi_rready,
    input wire [31:0] s_axis_tdata, input wire s_axis_tlast, s_axis_tvalid,
    output wire s_axis_tready
);
    (* ASYNC_REG="TRUE" *) reg [2:0] meta, synced;
    reg [DEBOUNCE_BITS-1:0] debounce;
    reg pressed, pending;
    wire press = (&debounce) && synced[2] && !pressed;
    always @(posedge aclk) begin
        if (!aresetn) begin
            meta<=0; synced<=0; debounce<=0; pressed<=0;
        end else begin
            meta<={btn,sw}; synced<=meta;
            if (synced[2]==pressed) debounce<=0;
            else if (&debounce) begin pressed<=synced[2]; debounce<=0; end
            else debounce<=debounce+1'b1;
        end
    end

    reg [31:0] frame_id;
    reg [14:0] area;
    reg [23:0] low_rgb[0:3], high_rgb[0:3];
    reg [1:0] selected;
    reg [3:0] filter_mask;
    reg [16:0] green_dom, blue_dom, red_margin;
    wire [17:0] dominance = selected==1 ? {1'b0,green_dom} :
                            selected==2 ? {1'b1,blue_dom} : 18'b0;
    reg start, complete;
    wire busy, done, valid, bad;
    wire [31:0] result_id;
    wire [31:0] processing_cycles, elapsed_cycles;
    wire [14:0] count;
    wire [7:0] cx,cy,x0,y0,x1,y1;
    wire active = busy || start;
    // A button press waits for the DMA packet to finish. Never reset an AXI bus mid-transfer.
    wire clear = (pending || press) && !active;
    wire finished = complete || done;
    assign led = {finished && bad,finished && valid,finished,active};
    tracker core(.clk(aclk),.reset(!aresetn || clear),.start(start),.frame_id(frame_id),
        .filter_enable(filter_mask[selected]),.dominance(dominance),
        .red_margin(filter_mask[selected] ? red_margin : 17'b0),
        .rgb_min(low_rgb[selected]),.rgb_max(high_rgb[selected]),.min_area(area),
        .s_axis_tdata(s_axis_tdata),.s_axis_tvalid(s_axis_tvalid),.s_axis_tlast(s_axis_tlast),
        .s_axis_tready(s_axis_tready),.busy(busy),.done(done),.target_valid(valid),
        .frame_error(bad),.result_id(result_id),.pixel_count(count),.center_x(cx),.center_y(cy),
        .processing_cycles(processing_cycles),.elapsed_cycles(elapsed_cycles),
        .x_min(x0),.y_min(y0),.x_max(x1),.y_max(y1));

    reg have_addr,have_data;
    reg [11:0] addr;
    reg [31:0] data;
    reg [3:0] strb;
    assign s_axi_awready = aresetn && !have_addr && !s_axi_bvalid;
    assign s_axi_wready = aresetn && !have_data && !s_axi_bvalid;
    assign s_axi_arready = aresetn && !s_axi_rvalid;
    function [31:0] merged(input [31:0] old);
        integer j;
        for(j=0;j<4;j=j+1) merged[j*8+:8]=strb[j]?data[j*8+:8]:old[j*8+:8];
    endfunction
    always @(posedge aclk) begin
        if (!aresetn) begin
            have_addr<=0; have_data<=0; s_axi_bvalid<=0; s_axi_bresp<=0;
            pending<=0; start<=0; complete<=0; selected<=0; frame_id<=0; area<=1;
            filter_mask<=0; red_margin<=0;
            green_dom<=0; blue_dom<=0;
            low_rgb[0]<=24'hc00000; high_rgb[0]<=24'hff3030;
            low_rgb[1]<=24'h00c000; high_rgb[1]<=24'h30ff30;
            low_rgb[2]<=24'h0000c0; high_rgb[2]<=24'h3030ff;
            low_rgb[3]<=24'hc0c000; high_rgb[3]<=24'hffff30;
        end else begin
            start<=0;
            if (done) complete<=1;
            if (press) pending<=1;
            if (clear) begin pending<=0; complete<=0; end
            if (s_axi_awvalid && s_axi_awready) begin addr<=s_axi_awaddr; have_addr<=1; end
            if (s_axi_wvalid && s_axi_wready) begin data<=s_axi_wdata; strb<=s_axi_wstrb; have_data<=1; end
            if (s_axi_bready) s_axi_bvalid<=0;
            if (have_addr && have_data) begin
                have_addr<=0; have_data<=0; s_axi_bvalid<=1; s_axi_bresp<=0;
                case (addr)
                    12'h000: if (strb[0]) begin
                        if (data[0]) begin
                            if (active || clear) s_axi_bresp<=2;
                            else begin selected<=synced[1:0]; start<=1; complete<=0; end
                        end else if (data[1]) complete<=0;
                    end
                    12'h008: frame_id<=merged(frame_id);
                    12'h00c: area<=merged(area);
                    12'h020,12'h028,12'h030,12'h038: low_rgb[addr[4:3]]<=merged(low_rgb[addr[4:3]]);
                    12'h024,12'h02c,12'h034,12'h03c: high_rgb[addr[4:3]]<=merged(high_rgb[addr[4:3]]);
                    12'h048: green_dom<=merged(green_dom);
                    12'h04c: blue_dom<=merged(blue_dom);
                    12'h054: if (strb[0]) filter_mask<=data[3:0];
                    12'h058: red_margin<=merged(red_margin);
                    default: s_axi_bresp<=2;
                endcase
            end
        end
    end
    always @(posedge aclk) begin
        if (!aresetn) begin s_axi_rvalid<=0; s_axi_rdata<=0; s_axi_rresp<=0; end
        else if (s_axi_arready && s_axi_arvalid) begin
            s_axi_rvalid<=1; s_axi_rresp<=0;
            case (s_axi_araddr)
                12'h000: s_axi_rdata<=0;
                12'h004: s_axi_rdata<={24'b0,synced[1:0],selected,bad,valid,finished,active};
                12'h008: s_axi_rdata<=frame_id;
                12'h00c: s_axi_rdata<=area;
                12'h010: s_axi_rdata<=result_id;
                12'h014: s_axi_rdata<=count;
                12'h018: s_axi_rdata<={16'b0,cy,cx};
                12'h01c: s_axi_rdata<={y1,x1,y0,x0};
                12'h040: s_axi_rdata<=processing_cycles;
                12'h044: s_axi_rdata<=elapsed_cycles;
                12'h048: s_axi_rdata<=green_dom;
                12'h04c: s_axi_rdata<=blue_dom;
                12'h050: s_axi_rdata<=32'h434F4C32; // COL2 feature ID
                12'h020,12'h028,12'h030,12'h038: s_axi_rdata<=low_rgb[s_axi_araddr[4:3]];
                12'h024,12'h02c,12'h034,12'h03c: s_axi_rdata<=high_rgb[s_axi_araddr[4:3]];
                12'h054: s_axi_rdata<=filter_mask;
                12'h058: s_axi_rdata<=red_margin;
                default: begin s_axi_rresp<=2; s_axi_rdata<=0; end
            endcase
        end else if (s_axi_rready) s_axi_rvalid<=0;
    end
endmodule
