create_project project_1 /home/ycheng/repos/temp/project_1 -part xc7z020clg400-2
add_files -fileset constrs_1 -norecurse /home/ycheng/repos/dual_cam/src/constrains/top_pin.xdc
add_files -norecurse /home/ycheng/repos/dual_cam/src/hdl/dual_cam.sv
update_compile_order -fileset sources_1
xczu2cg-sfvc784-2-i
import_files -norecurse /home/ycheng/repos/example/32_top_dual_ov5640_hdmi/rtl/top_dual_ov5640_hdmi.v