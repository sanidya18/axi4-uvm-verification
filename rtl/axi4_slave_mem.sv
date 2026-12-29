//=====================================================================
// axi4_slave_mem.sv
// Simple AXI4 slave memory - 1KB (256 x 32-bit), byte-addressable
// with narrow-transfer (AWSIZE/ARSIZE-aware) support
//=====================================================================

module axi4_slave_mem #(
    parameter ADDR_WIDTH = 32,
    parameter DATA_WIDTH = 32
)(
    input  logic                      aclk,
    input  logic                      aresetn,

    // Write Address Channel
    input  logic [ADDR_WIDTH-1:0]     awaddr,
    input  logic [7:0]                awlen,
    input  logic [2:0]                awsize,
    input  logic [1:0]                awburst,
    input  logic                      awvalid,
    output logic                      awready,

    // Write Data Channel
    input  logic [DATA_WIDTH-1:0]     wdata,
    input  logic [(DATA_WIDTH/8)-1:0] wstrb,
    input  logic                      wlast,
    input  logic                      wvalid,
    output logic                      wready,

    // Write Response Channel
    output logic [1:0]                bresp,
    output logic                      bvalid,
    input  logic                      bready,

    // Read Address Channel
    input  logic [ADDR_WIDTH-1:0]     araddr,
    input  logic [7:0]                arlen,
    input  logic [2:0]                arsize,
    input  logic [1:0]                arburst,
    input  logic                      arvalid,
    output logic                      arready,

    // Read Data Channel
    output logic [DATA_WIDTH-1:0]     rdata,
    output logic [1:0]                rresp,
    output logic                      rlast,
    output logic                      rvalid,
    input  logic                      rready
);

  // ---------------------------------------------------------------
  // Local params
  // ---------------------------------------------------------------
  localparam int WORD_BYTES = DATA_WIDTH/8;                // 4
  localparam logic [ADDR_WIDTH-1:0] MEM_BYTES = 32'd1024;  // 1KB, valid bytes 0x000-0x3FF

  localparam logic [1:0] RESP_OKAY   = 2'b00;
  localparam logic [1:0] RESP_SLVERR = 2'b10;

  localparam logic [1:0] BURST_FIXED = 2'b00;
  localparam logic [1:0] BURST_WRAP  = 2'b10;

  // Identity registers (read-only)
  localparam logic [31:0] REG_MEM_SIZE = 32'h0000_03F0;
  localparam logic [31:0] REG_STATUS   = 32'h0000_0001;
  localparam logic [31:0] REG_VERSION  = 32'h0000_0100;
  localparam logic [31:0] REG_SLAVE_ID = 32'hA541_0001;

  // ---------------------------------------------------------------
  // Memory array
  // ---------------------------------------------------------------
  logic [DATA_WIDTH-1:0] mem [0:255];

  // ---------------------------------------------------------------
  // FSM
  // ---------------------------------------------------------------
  typedef enum logic [1:0] {IDLE, WR_DATA, WR_RESP, RD_DATA} state_t;
  state_t state;

  logic [ADDR_WIDTH-1:0] wr_addr;
  logic [7:0]            wr_len;
  logic [1:0]            wr_burst;
  logic [2:0]            wr_size;
  logic                  wr_err;

  logic [ADDR_WIDTH-1:0] rd_addr;
  logic [7:0]            rd_len;
  logic [1:0]            rd_burst;
  logic [2:0]            rd_size;
  logic [7:0]            rd_beat_cnt;

  // ---------------------------------------------------------------
  // Helper functions
  // ---------------------------------------------------------------
  function automatic logic addr_out_of_range(input logic [ADDR_WIDTH-1:0] a, input logic [2:0] size);
    logic [2:0] align_mask;
    align_mask = (3'd1 << size) - 3'd1;   // size 0->0, 1->1, 2->3
    return (a >= MEM_BYTES) || ((a[1:0] & align_mask[1:0]) != 2'b00);
  endfunction

  function automatic logic is_readonly_reg(input logic [ADDR_WIDTH-1:0] a);
    return (a >= 32'h3F0) && (a < MEM_BYTES);
  endfunction

  function automatic logic [31:0] readonly_reg_word(input logic [ADDR_WIDTH-1:0] word_addr);
    case (word_addr)
      32'h3F0: return REG_MEM_SIZE;
      32'h3F4: return REG_STATUS;
      32'h3F8: return REG_VERSION;
      32'h3FC: return REG_SLAVE_ID;
      default: return 32'hDEAD_BEEF;
    endcase
  endfunction

  // Places the accessed bytes on their natural lane; other lanes read as 0
  function automatic logic [DATA_WIDTH-1:0] narrow_rdata(
      input logic [DATA_WIDTH-1:0] full_word,
      input logic [1:0]            byte_offset,
      input logic [2:0]            size
  );
    logic [DATA_WIDTH-1:0] result;
    result = '0;
    case (size)
      3'b000:  result[byte_offset*8 +: 8]  = full_word[byte_offset*8 +: 8];
      3'b001:  result[byte_offset*8 +: 16] = full_word[byte_offset*8 +: 16];
      default: result = full_word;
    endcase
    narrow_rdata = result;
  endfunction

  function automatic logic [ADDR_WIDTH-1:0] next_addr(
      input logic [ADDR_WIDTH-1:0] cur_addr,
      input logic [1:0]            burst,
      input logic [7:0]            len,   // AxLEN = beats-1
      input logic [2:0]            size
  );
    logic [ADDR_WIDTH-1:0] xfer_bytes, wrap_size, wrap_base, wrap_next;
    xfer_bytes = (1 << size);
    case (burst)
      BURST_FIXED: next_addr = cur_addr;
      BURST_WRAP: begin
        wrap_size = (len + 1) * xfer_bytes;
        wrap_base = (cur_addr / wrap_size) * wrap_size;
        wrap_next = cur_addr + xfer_bytes;
        next_addr = (wrap_next >= wrap_base + wrap_size) ? wrap_base : wrap_next;
      end
      default: next_addr = cur_addr + xfer_bytes; // INCR
    endcase
  endfunction

  // ---------------------------------------------------------------
  // Sequential FSM
  // ---------------------------------------------------------------
  always_ff @(posedge aclk or negedge aresetn) begin
    if (!aresetn) begin
      state       <= IDLE;
      awready     <= 1'b0;
      wready      <= 1'b0;
      bvalid      <= 1'b0;
      bresp       <= RESP_OKAY;
      arready     <= 1'b0;
      rvalid      <= 1'b0;
      rlast       <= 1'b0;
      rresp       <= RESP_OKAY;
      rdata       <= '0;
      rd_beat_cnt <= '0;
      wr_err      <= 1'b0;
      wr_addr     <= '0;
      wr_len      <= '0;
      wr_burst    <= '0;
      wr_size     <= '0;
      rd_addr     <= '0;
      rd_len      <= '0;
      rd_burst    <= '0;
      rd_size     <= '0;
    end else begin
      awready <= 1'b0;
      arready <= 1'b0;

      case (state)
        IDLE: begin
          bvalid <= 1'b0;
          rvalid <= 1'b0;
          rlast  <= 1'b0;
          if (awvalid) begin
            awready  <= 1'b1;
            wr_addr  <= awaddr;
            wr_len   <= awlen;
            wr_burst <= awburst;
            wr_size  <= awsize;
            wr_err   <= 1'b0;
            wready   <= 1'b1;
            state    <= WR_DATA;
          end else if (arvalid) begin
            arready     <= 1'b1;
            rd_addr     <= araddr;
            rd_len      <= arlen;
            rd_burst    <= arburst;
            rd_size     <= arsize;
            rd_beat_cnt <= '0;
            state       <= RD_DATA;
          end
        end

        WR_DATA: begin
          logic beat_err;
          wready <= 1'b1;
          if (wvalid && wready) begin
            beat_err = addr_out_of_range(wr_addr, wr_size);   // blocking - visible this cycle
            if (beat_err) begin
              wr_err <= 1'b1;
            end else if (!is_readonly_reg(wr_addr)) begin
              for (int b = 0; b < WORD_BYTES; b++)
                if (wstrb[b])
                  mem[wr_addr[9:2]][b*8 +: 8] <= wdata[b*8 +: 8];
            end
            // else: read-only register -> write silently ignored

            if (wlast) begin
              wready <= 1'b0;
              bresp  <= (wr_err || beat_err) ? RESP_SLVERR : RESP_OKAY;
              bvalid <= 1'b1;
              state  <= WR_RESP;
            end else begin
              wr_addr <= next_addr(wr_addr, wr_burst, wr_len, wr_size);
            end
          end
        end

        WR_RESP: begin
          if (bvalid && bready) begin
            bvalid <= 1'b0;
            state  <= IDLE;
          end
        end

        RD_DATA: begin
          if (!rvalid) begin
            if (addr_out_of_range(rd_addr, rd_size)) begin
              rdata <= '0;
              rresp <= RESP_SLVERR;
            end else if (is_readonly_reg(rd_addr)) begin
              rdata <= narrow_rdata(readonly_reg_word({rd_addr[31:2], 2'b00}), rd_addr[1:0], rd_size);
              rresp <= RESP_OKAY;
            end else begin
              rdata <= narrow_rdata(mem[rd_addr[9:2]], rd_addr[1:0], rd_size);
              rresp <= RESP_OKAY;
            end
            rlast  <= (rd_beat_cnt == rd_len);
            rvalid <= 1'b1;
          end else if (rvalid && rready) begin
            if (rlast) begin
              rvalid <= 1'b0;
              rlast  <= 1'b0;
              state  <= IDLE;
            end else begin
              rd_addr     <= next_addr(rd_addr, rd_burst, rd_len, rd_size);
              rd_beat_cnt <= rd_beat_cnt + 1'b1;
              rvalid      <= 1'b0; // 1-cycle bubble before next beat
            end
          end
        end

        default: state <= IDLE;
      endcase
    end
  end

endmodule
