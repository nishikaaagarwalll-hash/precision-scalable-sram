// ============================================================================
// Precision-mode control for a 128 x 64 precision-scalable SRAM
//
// Each 64-column row is split into 8 segments of 8 columns (divided wordline).
// A segment is the physical 8-bit access unit; MODE decides how it is used:
//
//   MODE   weight width  weights / segment  weights / row  density vs fixed 8-bit
//   2'b00     8-bit             1                 8               1x
//   2'b01     4-bit             2                16               2x
//   2'b10     2-bit             4                32               4x
//   2'b11     1-bit             8                64               8x
//
// Outputs
//   seg_en[7:0]  : local wordline enable - only the addressed segment's
//                  bitlines discharge (other 56 columns use no read energy)
//   sa_en[63:0]  : sense-amplifier enables
//                  burst = 1 : all 8 SAs of the segment fire -> 8/width weights per access
//                  burst = 0 : only the SAs of the addressed weight fire
//   n_weights    : number of weights delivered by this access
//
// weight_addr is the weight index inside the row (0..63); only the bits that
// are meaningful in the current mode are used.
// ============================================================================
module mode_control (
    input  wire [1:0]  mode,
    input  wire [5:0]  weight_addr,
    input  wire        rd_en,
    input  wire        burst,
    output reg  [7:0]  seg_en,
    output reg  [63:0] sa_en,
    output reg  [3:0]  width,
    output reg  [3:0]  n_weights
);
    integer i;
    reg [2:0] seg;
    reg [5:0] first_col;

    always @* begin
        case (mode)
            2'b00:   begin width = 4'd8; seg = weight_addr[2:0]; first_col = {weight_addr[2:0], 3'b000}; end
            2'b01:   begin width = 4'd4; seg = weight_addr[3:1]; first_col = {weight_addr[3:0], 2'b00};  end
            2'b10:   begin width = 4'd2; seg = weight_addr[4:2]; first_col = {weight_addr[4:0], 1'b0};   end
            default: begin width = 4'd1; seg = weight_addr[5:3]; first_col = weight_addr;               end
        endcase

        seg_en    = rd_en ? (8'd1 << seg) : 8'd0;
        n_weights = !rd_en ? 4'd0 : (burst ? (4'd8 / width) : 4'd1);

        for (i = 0; i < 64; i = i + 1)
            if (!rd_en)
                sa_en[i] = 1'b0;
            else if (burst)
                sa_en[i] = (i[5:3] == seg);
            else
                sa_en[i] = (i >= first_col) && (i < first_col + width);
    end
endmodule
