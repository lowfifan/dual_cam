// Top-level module for Zynq UltraScale+ Dual Camera System
// This module instantiates the Zynq block design and connects camera drivers

module zynq_dual_cam_top (
  // Differential system clocks
  input  logic        sys_clk_p,
  input  logic        sys_clk_n,
  input  logic        sys_rst_n,        // System reset, active low

  // Camera 1 interface
  input  logic        cam_pclk_1,       // CMOS pixel clock
  input  logic        cam_vsync_1,      // CMOS frame sync signal
  input  logic        cam_href_1,       // CMOS line sync signal
  input  logic [7:0]  cam_data_1,       // CMOS data
  output logic        cam_rst_n_1,      // CMOS reset signal, active low
  output logic        cam_pwdn_1,       // Power down mode select: 0-normal, 1-power down
  output logic        cam_scl_1,        // CMOS SCCB_SCL line
  inout               cam_sda_1,        // CMOS SCCB_SDA line

  // Camera 2 interface
  input  logic        cam_pclk_2,       // CMOS pixel clock
  input  logic        cam_vsync_2,      // CMOS frame sync signal
  input  logic        cam_href_2,       // CMOS line sync signal
  input  logic [7:0]  cam_data_2,       // CMOS data
  output logic        cam_rst_n_2,      // CMOS reset signal, active low
  output logic        cam_pwdn_2,       // Power down mode select: 0-normal, 1-power down
  output logic        cam_scl_2,        // CMOS SCCB_SCL line
  inout               cam_sda_2         // CMOS SCCB_SDA line
);

// Internal signals
logic sys_clk;
logic sys_rst;
logic pl_clk0;         // 100MHz from PS
logic pl_clk1;         // 200MHz from PS
logic pl_resetn0;

// Camera 1 AXI-Stream interface signals
logic        cam1_axis_tvalid;
logic        cam1_axis_tready;
logic [23:0] cam1_axis_tdata;   // RGB888 or similar
logic        cam1_axis_tlast;
logic        cam1_axis_tuser;

// Camera 2 AXI-Stream interface signals
logic        cam2_axis_tvalid;
logic        cam2_axis_tready;
logic [23:0] cam2_axis_tdata;
logic        cam2_axis_tlast;
logic        cam2_axis_tuser;

// Camera configuration signals
logic [12:0] cmos_h_pixel = 13'd1280;   // 1280x720 HD
logic [12:0] cmos_v_pixel = 13'd720;
logic [12:0] total_h_pixel = 13'd1650;  // Including blanking
logic [12:0] total_v_pixel = 13'd750;
logic        capture_start;
logic        cam1_init_done;
logic        cam2_init_done;

// Differential clock buffer
IBUFDS diff_clock_inst (
  .I  (sys_clk_p),
  .IB (sys_clk_n),
  .O  (sys_clk)
);

// System reset synchronization
assign sys_rst = ~sys_rst_n;

// OV5640 Camera 1 Driver instantiation
ov5640_driver u_ov5640_cam1 (
  .sys_clk          (pl_clk0),
  .sys_rst          (sys_rst | ~pl_resetn0),
  
  // Physical camera interface
  .cam_pclk         (cam_pclk_1),
  .cam_vsync        (cam_vsync_1),
  .cam_href         (cam_href_1),
  .cam_data         (cam_data_1),
  .cam_rst_n        (cam_rst_n_1),
  .cam_pwdn         (cam_pwdn_1),
  .cam_scl          (cam_scl_1),
  .cam_sda          (cam_sda_1),
  
  // Configuration
  .cmos_h_pixel     (cmos_h_pixel),
  .cmos_v_pixel     (cmos_v_pixel),
  .total_h_pixel    (total_h_pixel),
  .total_v_pixel    (total_v_pixel),
  .capture_start    (capture_start),
  .cam_init_done    (cam1_init_done),
  
  // AXI-Stream output
  .m_axis_tvalid    (cam1_axis_tvalid),
  .m_axis_tready    (cam1_axis_tready),
  .m_axis_tdata     (cam1_axis_tdata),
  .m_axis_tlast     (cam1_axis_tlast),
  .m_axis_tuser     (cam1_axis_tuser)
);

// OV5640 Camera 2 Driver instantiation
ov5640_driver u_ov5640_cam2 (
  .sys_clk          (pl_clk0),
  .sys_rst          (sys_rst | ~pl_resetn0),
  
  // Physical camera interface
  .cam_pclk         (cam_pclk_2),
  .cam_vsync        (cam_vsync_2),
  .cam_href         (cam_href_2),
  .cam_data         (cam_data_2),
  .cam_rst_n        (cam_rst_n_2),
  .cam_pwdn         (cam_pwdn_2),
  .cam_scl          (cam_scl_2),
  .cam_sda          (cam_sda_2),
  
  // Configuration
  .cmos_h_pixel     (cmos_h_pixel),
  .cmos_v_pixel     (cmos_v_pixel),
  .total_h_pixel    (total_h_pixel),
  .total_v_pixel    (total_v_pixel),
  .capture_start    (capture_start),
  .cam_init_done    (cam2_init_done),
  
  // AXI-Stream output
  .m_axis_tvalid    (cam2_axis_tvalid),
  .m_axis_tready    (cam2_axis_tready),
  .m_axis_tdata     (cam2_axis_tdata),
  .m_axis_tlast     (cam2_axis_tlast),
  .m_axis_tuser     (cam2_axis_tuser)
);

// Zynq Block Design Wrapper instantiation
zynq_dual_cam_bd_wrapper u_bd_wrapper (
  // System
  .sys_clk_p        (sys_clk_p),
  .sys_clk_n        (sys_clk_n),
  .sys_rst_n        (sys_rst_n),
  
  // Camera 1 ports (pass through to block design)
  .cam_pclk_1       (cam_pclk_1),
  .cam_vsync_1      (cam_vsync_1),
  .cam_href_1       (cam_href_1),
  .cam_data_1       (cam_data_1),
  .cam_rst_n_1      (cam_rst_n_1),
  .cam_pwdn_1       (cam_pwdn_1),
  .cam_scl_1        (cam_scl_1),
  .cam_sda_1        (cam_sda_1),
  
  // Camera 2 ports
  .cam_pclk_2       (cam_pclk_2),
  .cam_vsync_2      (cam_vsync_2),
  .cam_href_2       (cam_href_2),
  .cam_data_2       (cam_data_2),
  .cam_rst_n_2      (cam_rst_n_2),
  .cam_pwdn_2       (cam_pwdn_2),
  .cam_scl_2        (cam_scl_2),
  .cam_sda_2        (cam_sda_2),
  
  // AXI-Stream Camera 1 input
  .S_AXIS_CAM1_tdata  (cam1_axis_tdata),
  .S_AXIS_CAM1_tvalid (cam1_axis_tvalid),
  .S_AXIS_CAM1_tready (cam1_axis_tready),
  .S_AXIS_CAM1_tlast  (cam1_axis_tlast),
  .S_AXIS_CAM1_tuser  (cam1_axis_tuser),
  
  // AXI-Stream Camera 2 input
  .S_AXIS_CAM2_tdata  (cam2_axis_tdata),
  .S_AXIS_CAM2_tvalid (cam2_axis_tvalid),
  .S_AXIS_CAM2_tready (cam2_axis_tready),
  .S_AXIS_CAM2_tlast  (cam2_axis_tlast),
  .S_AXIS_CAM2_tuser  (cam2_axis_tuser)
);

// Start capture once both cameras are initialized
always_ff @(posedge pl_clk0) begin
  if (sys_rst | ~pl_resetn0) begin
    capture_start <= 1'b0;
  end else if (cam1_init_done && cam2_init_done) begin
    capture_start <= 1'b1;
  end
end

endmodule
