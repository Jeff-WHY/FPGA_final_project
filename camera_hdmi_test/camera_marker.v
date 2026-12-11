`timescale 1ns/1ps
// Mark the top-left 16 x 8 pixels white. One transfer per pixel.
module camera_marker (
    (* X_INTERFACE_PARAMETER = "ASSOCIATED_BUSIF s_axis:m_axis, ASSOCIATED_RESET aresetn" *)
    input wire aclk, input wire aresetn,
    input wire [23:0] s_axis_tdata, input wire [2:0] s_axis_tkeep, s_axis_tstrb,
    input wire s_axis_tvalid, s_axis_tuser, s_axis_tlast, output wire s_axis_tready,
    output wire [23:0] m_axis_tdata, output wire [2:0] m_axis_tkeep, m_axis_tstrb,
    output wire m_axis_tvalid, m_axis_tuser, m_axis_tlast, input wire m_axis_tready
);
    reg [11:0] next_x, next_y;
    wire [11:0] x = s_axis_tuser ? 12'd0 : next_x;
    wire [11:0] y = s_axis_tuser ? 12'd0 : next_y;
    assign m_axis_tdata = (x < 16 && y < 8) ? 24'hffffff : s_axis_tdata;
    assign {m_axis_tvalid, m_axis_tuser, m_axis_tlast, m_axis_tkeep, m_axis_tstrb} =
           {s_axis_tvalid, s_axis_tuser, s_axis_tlast, s_axis_tkeep, s_axis_tstrb};
    assign s_axis_tready = m_axis_tready;
    always @(posedge aclk) begin
        if (!aresetn) begin
            next_x <= 0;
            next_y <= 0;
        end else if (s_axis_tvalid && s_axis_tready) begin
            next_x <= s_axis_tlast ? 12'd0 : x + 1'b1;
            next_y <= s_axis_tlast ? y + 1'b1 : y;
        end
    end
endmodule
