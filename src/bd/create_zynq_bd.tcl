# Zynq UltraScale+ MPSoC Block Design for Dual Camera System
# This script creates a block design with PS configured for PetaLinux and PL logic for dual cameras

# Create block design
create_bd_design "zynq_dual_cam_bd"

# Add Zynq UltraScale+ MPSoC IP
create_bd_cell -type ip -vlnv xilinx.com:ip:zynq_ultra_ps_e:3.5 zynq_ultra_ps_e_0

# Configure Zynq PS for PetaLinux
set_property -dict [list \
  CONFIG.PSU__USE__M_AXI_GP0 {1} \
  CONFIG.PSU__USE__M_AXI_GP1 {0} \
  CONFIG.PSU__USE__M_AXI_GP2 {0} \
  CONFIG.PSU__MAXIGP0__DATA_WIDTH {32} \
  CONFIG.PSU__CRL_APB__PL0_REF_CTRL__FREQMHZ {100} \
  CONFIG.PSU__CRL_APB__PL1_REF_CTRL__FREQMHZ {200} \
  CONFIG.PSU__FPGA_PL0_ENABLE {1} \
  CONFIG.PSU__FPGA_PL1_ENABLE {1} \
] [get_bd_cells zynq_ultra_ps_e_0]

# Enable HP slave ports in FPD
startgroup
set_property -dict [list \
  CONFIG.PSU__USE__S_AXI_GP2 {1} \
  CONFIG.PSU__USE__S_AXI_GP3 {1} \
  CONFIG.PSU__SAXIGP2__DATA_WIDTH {64} \
  CONFIG.PSU__SAXIGP3__DATA_WIDTH {64} \
] [get_bd_cells zynq_ultra_ps_e_0]
endgroup

# Regenerate to expose the S_AXI_HPx_FPD ports
regenerate_bd_layout

# Configure DDR
set_property -dict [list \
  CONFIG.PSU__DDR_HIGH_ADDRESS_GUI_ENABLE {1} \
] [get_bd_cells zynq_ultra_ps_e_0]

# Enable Ethernet 0 for SSH access (EMIO - routed to PL)
set_property -dict [list \
  CONFIG.PSU__ENET0__PERIPHERAL__ENABLE {1} \
  CONFIG.PSU__ENET0__PERIPHERAL__IO {EMIO} \
  CONFIG.PSU__ENET0__GRP_MDIO__ENABLE {1} \
  CONFIG.PSU__ENET0__GRP_MDIO__IO {EMIO} \
] [get_bd_cells zynq_ultra_ps_e_0]

# Enable SD0 for boot
set_property -dict [list \
  CONFIG.PSU__SD0__PERIPHERAL__ENABLE {1} \
  CONFIG.PSU__SD0__PERIPHERAL__IO {MIO 13 .. 16 21 22} \
  CONFIG.PSU__SD0__GRP_CD__ENABLE {1} \
  CONFIG.PSU__SD0__GRP_CD__IO {MIO 24} \
  CONFIG.PSU__SD0__SLOT_TYPE {SD 2.0} \
] [get_bd_cells zynq_ultra_ps_e_0]

# Enable UART0 for console
set_property -dict [list \
  CONFIG.PSU__UART0__PERIPHERAL__ENABLE {1} \
  CONFIG.PSU__UART0__PERIPHERAL__IO {MIO 18 .. 19} \
] [get_bd_cells zynq_ultra_ps_e_0]

# Enable USB0 (optional)
set_property -dict [list \
  CONFIG.PSU__USB0__PERIPHERAL__ENABLE {1} \
  CONFIG.PSU__USB0__PERIPHERAL__IO {MIO 52 .. 63} \
] [get_bd_cells zynq_ultra_ps_e_0]

# Add AXI DMA for Camera 1
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_cam1
set_property -dict [list \
  CONFIG.c_include_sg {0} \
  CONFIG.c_sg_include_stscntrl_strm {0} \
  CONFIG.c_sg_length_width {16} \
  CONFIG.c_include_mm2s {0} \
  CONFIG.c_include_s2mm {1} \
  CONFIG.c_s2mm_burst_size {64} \
  CONFIG.c_m_axi_s2mm_data_width {64} \
  CONFIG.c_m_axis_mm2s_tdata_width {32} \
  CONFIG.c_s_axis_s2mm_tdata_width {32} \
] [get_bd_cells axi_dma_cam1]

# Add AXI DMA for Camera 2
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_dma:7.1 axi_dma_cam2
set_property -dict [list \
  CONFIG.c_include_sg {0} \
  CONFIG.c_sg_include_stscntrl_strm {0} \
  CONFIG.c_sg_length_width {16} \
  CONFIG.c_include_mm2s {0} \
  CONFIG.c_include_s2mm {1} \
  CONFIG.c_s2mm_burst_size {64} \
  CONFIG.c_m_axi_s2mm_data_width {64} \
  CONFIG.c_m_axis_mm2s_tdata_width {32} \
  CONFIG.c_s_axis_s2mm_tdata_width {32} \
] [get_bd_cells axi_dma_cam2]

# Add AXI Interconnect for GP0 (control interface)
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_gp0
set_property -dict [list \
  CONFIG.NUM_MI {2} \
  CONFIG.NUM_SI {1} \
] [get_bd_cells axi_interconnect_gp0]

# Add AXI Interconnect for HP0 (Camera 1 data)
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_hp0
set_property -dict [list \
  CONFIG.NUM_MI {1} \
  CONFIG.NUM_SI {1} \
] [get_bd_cells axi_interconnect_hp0]

# Add AXI Interconnect for HP1 (Camera 2 data)
create_bd_cell -type ip -vlnv xilinx.com:ip:axi_interconnect:2.1 axi_interconnect_hp1
set_property -dict [list \
  CONFIG.NUM_MI {1} \
  CONFIG.NUM_SI {1} \
] [get_bd_cells axi_interconnect_hp1]

# Add Processor System Reset for pl_clk0 (100MHz)
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_0

# Add Processor System Reset for pl_clk1 (200MHz)
create_bd_cell -type ip -vlnv xilinx.com:ip:proc_sys_reset:5.0 proc_sys_reset_1

# Add AXI Stream Data FIFOs for clock domain crossing and width conversion
# These handle 100MHz input from cameras and 200MHz output to DMA
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo:2.0 axis_fifo_cam1
set_property -dict [list \
  CONFIG.TDATA_NUM_BYTES {3} \
  CONFIG.FIFO_DEPTH {2048} \
  CONFIG.HAS_TKEEP {0} \
  CONFIG.HAS_TLAST {1} \
  CONFIG.IS_ACLK_ASYNC {1} \
] [get_bd_cells axis_fifo_cam1]

create_bd_cell -type ip -vlnv xilinx.com:ip:axis_data_fifo:2.0 axis_fifo_cam2
set_property -dict [list \
  CONFIG.TDATA_NUM_BYTES {3} \
  CONFIG.FIFO_DEPTH {2048} \
  CONFIG.HAS_TKEEP {0} \
  CONFIG.HAS_TLAST {1} \
  CONFIG.IS_ACLK_ASYNC {1} \
] [get_bd_cells axis_fifo_cam2]

# Add AXI Data Width Converter after FIFO (now same clock domain)
create_bd_cell -type ip -vlnv xilinx.com:ip:axis_dwidth_converter:1.1 axis_dwidth_conv_cam1
set_property -dict [list \
  CONFIG.S_TDATA_NUM_BYTES {3} \
  CONFIG.M_TDATA_NUM_BYTES {4} \
] [get_bd_cells axis_dwidth_conv_cam1]

create_bd_cell -type ip -vlnv xilinx.com:ip:axis_dwidth_converter:1.1 axis_dwidth_conv_cam2
set_property -dict [list \
  CONFIG.S_TDATA_NUM_BYTES {3} \
  CONFIG.M_TDATA_NUM_BYTES {4} \
] [get_bd_cells axis_dwidth_conv_cam2]

# Make external ports for camera interfaces
# Camera 1
create_bd_port -dir I -type clk cam_pclk_1
create_bd_port -dir I cam_vsync_1
create_bd_port -dir I cam_href_1
create_bd_port -dir I -from 7 -to 0 cam_data_1
create_bd_port -dir O cam_rst_n_1
create_bd_port -dir O cam_pwdn_1
create_bd_port -dir O cam_scl_1
create_bd_port -dir IO cam_sda_1

# Camera 2
create_bd_port -dir I -type clk cam_pclk_2
create_bd_port -dir I cam_vsync_2
create_bd_port -dir I cam_href_2
create_bd_port -dir I -from 7 -to 0 cam_data_2
create_bd_port -dir O cam_rst_n_2
create_bd_port -dir O cam_pwdn_2
create_bd_port -dir O cam_scl_2
create_bd_port -dir IO cam_sda_2

# System clock and reset
create_bd_port -dir I -type clk sys_clk_p
create_bd_port -dir I -type clk sys_clk_n
create_bd_port -dir I -type rst sys_rst_n

# Connect clocks
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins proc_sys_reset_0/slowest_sync_clk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_dma_cam1/s_axi_lite_aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_dma_cam2/s_axi_lite_aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_interconnect_gp0/ACLK]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_interconnect_gp0/S00_ACLK]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_interconnect_gp0/M00_ACLK]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axi_interconnect_gp0/M01_ACLK]

# Connect PS AXI port clocks
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins zynq_ultra_ps_e_0/maxihpm0_fpd_aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk1] [get_bd_pins zynq_ultra_ps_e_0/saxihp0_fpd_aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk1] [get_bd_pins zynq_ultra_ps_e_0/saxihp1_fpd_aclk]

# Use pl_clk1 (200MHz) for data path - DMA, interconnects, and width converters
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk1] [get_bd_pins axi_dma_cam1/m_axi_s2mm_aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk1] [get_bd_pins axi_dma_cam2/m_axi_s2mm_aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk1] [get_bd_pins axi_interconnect_hp0/ACLK]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk1] [get_bd_pins axi_interconnect_hp0/S00_ACLK]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk1] [get_bd_pins axi_interconnect_hp0/M00_ACLK]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk1] [get_bd_pins axi_interconnect_hp1/ACLK]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk1] [get_bd_pins axi_interconnect_hp1/S00_ACLK]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk1] [get_bd_pins axi_interconnect_hp1/M00_ACLK]

# FIFOs: input side on pl_clk0 (100MHz from cameras), output side on pl_clk1 (200MHz to DMA)
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axis_fifo_cam1/s_axis_aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk1] [get_bd_pins axis_fifo_cam1/m_axis_aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk0] [get_bd_pins axis_fifo_cam2/s_axis_aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk1] [get_bd_pins axis_fifo_cam2/m_axis_aclk]

# Width converters on pl_clk1 (200MHz) after FIFO
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk1] [get_bd_pins axis_dwidth_conv_cam1/aclk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk1] [get_bd_pins axis_dwidth_conv_cam2/aclk]

# Connect resets
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_resetn0] [get_bd_pins proc_sys_reset_0/ext_reset_in]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_clk1] [get_bd_pins proc_sys_reset_1/slowest_sync_clk]
connect_bd_net [get_bd_pins zynq_ultra_ps_e_0/pl_resetn0] [get_bd_pins proc_sys_reset_1/ext_reset_in]
connect_bd_net [get_bd_pins proc_sys_reset_0/peripheral_aresetn] [get_bd_pins axi_dma_cam1/axi_resetn]
connect_bd_net [get_bd_pins proc_sys_reset_0/peripheral_aresetn] [get_bd_pins axi_dma_cam2/axi_resetn]
connect_bd_net [get_bd_pins proc_sys_reset_0/interconnect_aresetn] [get_bd_pins axi_interconnect_gp0/ARESETN]
connect_bd_net [get_bd_pins proc_sys_reset_0/peripheral_aresetn] [get_bd_pins axi_interconnect_gp0/S00_ARESETN]
connect_bd_net [get_bd_pins proc_sys_reset_0/peripheral_aresetn] [get_bd_pins axi_interconnect_gp0/M00_ARESETN]
connect_bd_net [get_bd_pins proc_sys_reset_0/peripheral_aresetn] [get_bd_pins axi_interconnect_gp0/M01_ARESETN]
connect_bd_net [get_bd_pins proc_sys_reset_1/interconnect_aresetn] [get_bd_pins axi_interconnect_hp0/ARESETN]
connect_bd_net [get_bd_pins proc_sys_reset_1/peripheral_aresetn] [get_bd_pins axi_interconnect_hp0/S00_ARESETN]
connect_bd_net [get_bd_pins proc_sys_reset_1/peripheral_aresetn] [get_bd_pins axi_interconnect_hp0/M00_ARESETN]
connect_bd_net [get_bd_pins proc_sys_reset_1/interconnect_aresetn] [get_bd_pins axi_interconnect_hp1/ARESETN]
connect_bd_net [get_bd_pins proc_sys_reset_1/peripheral_aresetn] [get_bd_pins axi_interconnect_hp1/S00_ARESETN]
connect_bd_net [get_bd_pins proc_sys_reset_1/peripheral_aresetn] [get_bd_pins axi_interconnect_hp1/M00_ARESETN]
connect_bd_net [get_bd_pins proc_sys_reset_0/peripheral_aresetn] [get_bd_pins axis_fifo_cam1/s_axis_aresetn]
connect_bd_net [get_bd_pins proc_sys_reset_0/peripheral_aresetn] [get_bd_pins axis_fifo_cam2/s_axis_aresetn]
connect_bd_net [get_bd_pins proc_sys_reset_1/peripheral_aresetn] [get_bd_pins axis_dwidth_conv_cam1/aresetn]
connect_bd_net [get_bd_pins proc_sys_reset_1/peripheral_aresetn] [get_bd_pins axis_dwidth_conv_cam2/aresetn]

# Connect AXI control interfaces (GP0)
# Find all interface pins dynamically
set gp_master [get_bd_intf_pins -filter {MODE == Master && NAME =~ "*HPM*"} zynq_ultra_ps_e_0/*]
set all_slaves [get_bd_intf_pins -filter {MODE == Slave} zynq_ultra_ps_e_0/*]

puts "INFO: Found GP master: $gp_master"
puts "INFO: All slave ports: $all_slaves"

# The S_AXI_HP0_FPD and S_AXI_HP1_FPD should now exist
set hp0_slave [get_bd_intf_pins -filter {NAME =~ "*HP0*"} zynq_ultra_ps_e_0/*]
set hp1_slave [get_bd_intf_pins -filter {NAME =~ "*HP1*"} zynq_ultra_ps_e_0/*]

puts "INFO: Found HP0: $hp0_slave"
puts "INFO: Found HP1: $hp1_slave"

if {$gp_master != ""} {
    connect_bd_intf_net $gp_master [get_bd_intf_pins axi_interconnect_gp0/S00_AXI]
    connect_bd_intf_net [get_bd_intf_pins axi_interconnect_gp0/M00_AXI] [get_bd_intf_pins axi_dma_cam1/S_AXI_LITE]
    connect_bd_intf_net [get_bd_intf_pins axi_interconnect_gp0/M01_AXI] [get_bd_intf_pins axi_dma_cam2/S_AXI_LITE]
} else {
    error "ERROR: Could not find GP master port"
}

# Connect AXI data interfaces (HP ports)
if {$hp0_slave != ""} {
    connect_bd_intf_net [get_bd_intf_pins axi_dma_cam1/M_AXI_S2MM] [get_bd_intf_pins axi_interconnect_hp0/S00_AXI]
    connect_bd_intf_net [get_bd_intf_pins axi_interconnect_hp0/M00_AXI] $hp0_slave
} else {
    error "ERROR: Could not find HP0 slave port"
}

if {$hp1_slave != ""} {
    connect_bd_intf_net [get_bd_intf_pins axi_dma_cam2/M_AXI_S2MM] [get_bd_intf_pins axi_interconnect_hp1/S00_AXI]
    connect_bd_intf_net [get_bd_intf_pins axi_interconnect_hp1/M00_AXI] $hp1_slave
} else {
    error "ERROR: Could not find HP1 slave port"
}

# Connect AXI-Stream data path: Camera -> FIFO (CDC) -> Width Converter -> DMA
# External ports (100MHz) -> FIFO input
create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:axis_rtl:1.0 S_AXIS_CAM1
create_bd_intf_port -mode Slave -vlnv xilinx.com:interface:axis_rtl:1.0 S_AXIS_CAM2

# Connect before setting properties
connect_bd_intf_net [get_bd_intf_ports S_AXIS_CAM1] [get_bd_intf_pins axis_fifo_cam1/S_AXIS]
connect_bd_intf_net [get_bd_intf_ports S_AXIS_CAM2] [get_bd_intf_pins axis_fifo_cam2/S_AXIS]

# Set frequency and data width to match the FIFO's actual requirements
set pl_clk0_freq [get_property CONFIG.FREQ_HZ [get_bd_pins zynq_ultra_ps_e_0/pl_clk0]]
puts "INFO: Setting S_AXIS_CAM ports to pl_clk0 frequency: $pl_clk0_freq"
set_property CONFIG.FREQ_HZ $pl_clk0_freq [get_bd_intf_ports S_AXIS_CAM1]
set_property CONFIG.FREQ_HZ $pl_clk0_freq [get_bd_intf_ports S_AXIS_CAM2]
set_property CONFIG.TDATA_NUM_BYTES 3 [get_bd_intf_ports S_AXIS_CAM1]
set_property CONFIG.TDATA_NUM_BYTES 3 [get_bd_intf_ports S_AXIS_CAM2]

# FIFO output (200MHz) -> Width Converter
connect_bd_intf_net [get_bd_intf_pins axis_fifo_cam1/M_AXIS] [get_bd_intf_pins axis_dwidth_conv_cam1/S_AXIS]
connect_bd_intf_net [get_bd_intf_pins axis_fifo_cam2/M_AXIS] [get_bd_intf_pins axis_dwidth_conv_cam2/S_AXIS]

# Width Converter output -> DMA
connect_bd_intf_net [get_bd_intf_pins axis_dwidth_conv_cam1/M_AXIS] [get_bd_intf_pins axi_dma_cam1/S_AXIS_S2MM]
connect_bd_intf_net [get_bd_intf_pins axis_dwidth_conv_cam2/M_AXIS] [get_bd_intf_pins axi_dma_cam2/S_AXIS_S2MM]

# Assign addresses
assign_bd_address [get_bd_addr_segs {axi_dma_cam1/S_AXI_LITE/Reg }]
assign_bd_address [get_bd_addr_segs {axi_dma_cam2/S_AXI_LITE/Reg }]
assign_bd_address [get_bd_addr_segs {zynq_ultra_ps_e_0/SAXIGP2/HP0_DDR_LOW }]
assign_bd_address [get_bd_addr_segs {zynq_ultra_ps_e_0/SAXIGP3/HP1_DDR_LOW }]

# Validate and save
validate_bd_design
save_bd_design

# Generate the HDL wrapper
puts "INFO: Generating HDL wrapper..."
make_wrapper -files [get_files */zynq_dual_cam_bd.bd] -top
set wrapper_path [get_property DIRECTORY [current_project]]/dual_cam.gen/sources_1/bd/zynq_dual_cam_bd/hdl/zynq_dual_cam_bd_wrapper.v
add_files -norecurse $wrapper_path

puts "INFO: Block design and wrapper created successfully!"
