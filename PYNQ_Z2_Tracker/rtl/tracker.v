`timescale 1ns/1ps
// One 160x120 frame per start. One 0x00RRGGBB word per accepted beat.
module tracker (
    input wire clk, reset, start,
    input wire [31:0] frame_id,
    input wire [23:0] rgb_min, rgb_max,
    // {blue_select, enable, margin over red, margin over other channel}
    input wire [17:0] dominance,
    input wire filter_enable,
    input wire [16:0] red_margin,
    input wire [14:0] min_area,
    input wire [31:0] s_axis_tdata,
    input wire s_axis_tvalid, s_axis_tlast,
    output wire s_axis_tready, busy,
    output reg done, frame_error, target_valid,
    output reg [31:0] result_id,
    output reg [31:0] processing_cycles, elapsed_cycles,
    output reg [14:0] pixel_count,
    output reg [7:0] center_x, center_y, x_min, y_min, x_max, y_max
);
    localparam IDLE=0, SCAN=1, CHECK=2, DIV_X=3, DIV_Y=4, PUBLISH=5, DROP=6, DRAIN=7;
    reg [2:0] state;
    reg [31:0] id;
    reg [23:0] lo, hi;
    reg [14:0] area, n;
    reg [17:0] dom;
    reg [16:0] red_dom;
    reg [7:0] x, y, left_x, right_x, top_y, bottom_y;
    reg [20:0] sx, sy;
    reg bad;
    wire [7:0] r=s_axis_tdata[23:16], g=s_axis_tdata[15:8], b=s_axis_tdata[7:0];
    // Nine-bit comparisons prevent an 8-bit sum from wrapping on bright pixels.
    wire [8:0] primary_color = {1'b0, dom[17] ? b : g};
    wire [8:0] other_color = {1'b0, dom[17] ? g : b};
    wire dominant = !dom[16] ||
                    (primary_color >= {1'b0,r} + {1'b0,dom[15:8]} &&
                     primary_color >= other_color + {1'b0,dom[7:0]});
    wire red_ok = !red_dom[16] ||
                  ({1'b0,r} >= {1'b0,g} + {1'b0,red_dom[15:8]} &&
                   {1'b0,r} >= {1'b0,b} + {1'b0,red_dom[7:0]});
    wire hit = red_ok && dominant && r>=lo[23:16] && r<=hi[23:16] && g>=lo[15:8] && g<=hi[15:8]
               && b>=lo[7:0] && b<=hi[7:0];
    wire last_pixel = x==159 && y==119;
    wire detected = !bad && n!=0 && n>=area;
    assign busy = state!=IDLE;
    assign s_axis_tready = !reset && (state==SCAN || state==DROP);

    // The center of a 3x3 window trails its bottom-right corner by 161
    // pixels. Registering the newest hit adds one beat. The first 162
    // shifts prime the window. Zero padding prevents row or frame wrap.
    reg filter_on;
    reg [322:0] history;
    reg [7:0] warmup, fx, fy;
    wire advance = (state==SCAN && s_axis_tvalid) || state==DRAIN;
    wire west = fx!=0, east = fx!=159, north = fy!=0, south = fy!=119;
    wire [3:0] neighbors = {3'b0, north && west && history[322]}
                         + (north && history[321]) + (north && east && history[320])
                         + (west && history[162]) + (east && history[160])
                         + (south && west && history[2]) + (south && history[1])
                         + (south && east && history[0]);
    wire keep = filter_on ? (warmup==0 && history[161] && neighbors>=7) : hit;
    wire [7:0] px = filter_on ? fx : x;
    wire [7:0] py = filter_on ? fy : y;

    // Old shift register contents cannot contribute before their row is
    // valid. Leave it unreset for shift-register LUT inference.
    always @(posedge clk) begin
        if (!reset && filter_on && advance)
            history <= {history[321:0],state==SCAN && hit};
    end

    // Count each busy edge through PUBLISH. Processing skips only the wait
    // before the first handshake. Saturate on an exceptionally long stall.
    reg [31:0] processing, elapsed;
    wire [31:0] next_processing = (&processing) ? processing : processing + 1'b1;
    wire [31:0] next_elapsed = (&elapsed) ? elapsed : elapsed + 1'b1;
    always @(posedge clk) begin
        if (reset || !busy) begin
            processing <= 0;
            elapsed <= 0;
        end else begin
            elapsed <= next_elapsed;
            if (processing != 0 || (s_axis_tvalid && s_axis_tready))
                processing <= next_processing;
        end
    end

    // Centroids fit in eight bits. Subtract shifted divisors MSB first.
    reg [22:0] divisor, remainder;
    reg [7:0] quotient, cx;
    reg [2:0] bit_index;
    wire take = remainder >= divisor;
    wire [7:0] next_q = {quotient[6:0], take};

    always @(posedge clk) begin
        if (reset) begin
            state <= IDLE;
            filter_on <= 0;
            done <= 0;
            frame_error <= 0;
            target_valid <= 0;
            result_id <= 0;
            processing_cycles <= 0;
            elapsed_cycles <= 0;
            pixel_count <= 0;
            {center_x,center_y,x_min,y_min,x_max,y_max} <= 0;
        end else begin
            done <= 0;
            if (advance && filter_on) begin
                if (warmup!=0) warmup <= warmup-1'b1;
                else if (fx==159) begin fx<=0; fy<=fy+1'b1; end
                else fx<=fx+1'b1;
            end
            if (advance && keep) begin
                n <= n+1'b1;
                sx <= sx+px;
                sy <= sy+py;
                if (px<left_x) left_x <= px;
                if (px>right_x) right_x <= px;
                if (py<top_y) top_y <= py;
                if (py>bottom_y) bottom_y <= py;
            end
            case (state)
                IDLE: if (start) begin
                    id <= frame_id;
                    dom <= dominance;
                    red_dom <= red_margin;
                    filter_on <= filter_enable;
                    warmup <= 162; fx <= 0; fy <= 0;
                    lo <= rgb_min;
                    hi <= rgb_max;
                    area <= min_area;
                    bad <= 0;
                    x <= 0; y <= 0;
                    sx <= 0; sy <= 0; n <= 0;
                    left_x <= 159; right_x <= 0;
                    top_y <= 119; bottom_y <= 0;
                    state <= SCAN;
                end
                SCAN: if (s_axis_tvalid) begin
                    if (s_axis_tlast || last_pixel) begin
                        bad <= s_axis_tlast != last_pixel;
                        if (!s_axis_tlast) state <= DROP;
                        else if (last_pixel && filter_on) state <= DRAIN;
                        else state <= CHECK;
                    end else if (x==159) begin
                        x <= 0;
                        y <= y+1'b1;
                    end else x <= x+1'b1;
                end
                DRAIN: if (fx==159 && fy==119) state <= CHECK;
                // Consume the rest of an oversized packet to resynchronize.
                DROP: if (s_axis_tvalid && s_axis_tlast) state <= CHECK;
                CHECK: begin
                    remainder <= sx;
                    divisor <= {n,7'b0};
                    quotient <= 0;
                    bit_index <= 7;
                    state <= detected ? DIV_X : PUBLISH;
                end
                DIV_X, DIV_Y: begin
                    if (bit_index==0 && state==DIV_X) begin
                        cx <= next_q;
                        remainder <= sy;
                        divisor <= {n,7'b0};
                        quotient <= 0;
                        bit_index <= 7;
                        state <= DIV_Y;
                    end else begin
                        if (take) remainder <= remainder-divisor;
                        divisor <= divisor>>1;
                        quotient <= next_q;
                        if (bit_index==0) state <= PUBLISH;
                        else bit_index <= bit_index-1'b1;
                    end
                end
                PUBLISH: begin
                    result_id <= id;
                    processing_cycles <= next_processing;
                    elapsed_cycles <= next_elapsed;
                    frame_error <= bad;
                    target_valid <= detected;
                    pixel_count <= bad ? 0 : n;
                    {center_x,center_y,x_min,y_min,x_max,y_max} <= detected ?
                        {cx,quotient,left_x,top_y,right_x,bottom_y} : 48'b0;
                    done <= 1;
                    state <= IDLE;
                end
                default: state <= IDLE;
            endcase
        end
    end
endmodule
