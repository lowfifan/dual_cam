import os
import subprocess
import shutil

class vivado_tcl:
    def __init__(self, top=None, device_part=None, **kwargs):
        self.top = top
        self.device_part = device_part
        self.project_name = kwargs.get("project_name", "vivado_project")
        self.parallel_jobs = kwargs.get("parallel_jobs", 12)
        self.use_block_design = kwargs.get("use_block_design", False)
        self.bd_tcl_file = kwargs.get("bd_tcl_file", None)
        
        self.path_dir = self.get_path()
        self.filesets = self.get_fileset()

        self.create_prj()
        self.gen_bitstream()

    vivado_cmd = lambda tcl_path: f"vivado -nolog -nojournal -mode batch -source {tcl_path}"

    def get_path(self):
        path_dir = {}
        path_dir["current_path"] = os.path.dirname(os.path.realpath(__file__))
        path_dir["root_path"] = os.path.abspath(os.path.join(path_dir["current_path"], os.pardir))
        path_dir["output_path"] = os.path.join(path_dir["root_path"], "output")
        path_dir["tcl_path"] = os.path.join(path_dir["output_path"], "tcl")
        path_dir["temp_path"] = os.path.join(path_dir["output_path"], "temp")

        for path in [path_dir['output_path'], path_dir['tcl_path'], path_dir['temp_path']]:
            if not os.path.exists(path):
                os.makedirs(path)

        return path_dir
    
    def get_fileset(self):
        filesets = {}
        filesets["hdl_sources"] = []
        filesets["constraints"] = []
        filesets["bd_scripts"] = []

        hdl_suffix = (".v", ".sv", ".vhd", ".vhdl")
        for root, dirs, files in os.walk(self.path_dir["root_path"]):
            # Skip output directory
            if "output" in root:
                continue
            
            for file in files:
                file_path = os.path.join(root, file)
                if file.endswith(hdl_suffix):
                    filesets["hdl_sources"].append(file_path)
                elif file.endswith(".xdc"):
                    filesets["constraints"].append(file_path)
                elif file.endswith(".tcl") and "bd" in root:
                    filesets["bd_scripts"].append(file_path)

        return filesets
    
    def execute_tcl(self, tcl_name, tcl_content):
        tcl_path = os.path.join(self.path_dir["tcl_path"], tcl_name)
        with open(tcl_path, "w") as f:
            f.write(tcl_content)
        
        try:
            result = subprocess.run(
                vivado_tcl.vivado_cmd(tcl_path), 
                shell=True,
                capture_output=True,
                text=True
            )
            print(f"Executed {tcl_name}")
            if result.returncode != 0:
                print(f"ERROR: {tcl_name} failed!")
                print(f"Error output: {result.stderr}")
                return False
            return True
        except Exception as e: 
            print(f"Exception executing {tcl_name}: {e}")
            return False
    
    def create_prj(self):
        hdl_sources = " ".join(self.filesets["hdl_sources"])
        constraints = " ".join(self.filesets["constraints"])
        
        cmd = f"""
# Create Vivado project
create_project {self.project_name} {os.path.join(self.path_dir['temp_path'], self.project_name)} -part {self.device_part} -force

# Set project properties
set_property target_language Verilog [current_project]
set_property simulator_language Mixed [current_project]
"""

        if self.use_block_design and self.bd_tcl_file:
            # For Zynq projects with block design
            cmd += f"""
# Add HDL sources
add_files -norecurse {{{hdl_sources}}}

# Create block design from TCL
source {self.bd_tcl_file}

# Add constraints
add_files -fileset constrs_1 -norecurse {{{constraints}}}

# Set top module to the custom top (which instantiates the block design wrapper)
set_property top {''.join(self.top.split('.')[:-1])} [current_fileset]
update_compile_order -fileset sources_1

# Generate block design output products
generate_target all [get_files zynq_dual_cam_bd.bd]
export_ip_user_files -of_objects [get_files zynq_dual_cam_bd.bd] -no_script -sync -force -quiet
create_ip_run [get_files -of_objects [get_fileset sources_1] zynq_dual_cam_bd.bd]
"""
        else:
            # For regular FPGA projects
            cmd += f"""
# Add all HDL sources
add_files -force -fileset sources_1 -norecurse {{{hdl_sources}}} 

# Add constraints
add_files -force -fileset constrs_1 -norecurse {{{constraints}}} 

# Set top file
set_property top_file {self.top} [current_fileset] 
set_property top {''.join(self.top.split('.')[:-1])} [current_fileset]
update_compile_order -fileset sources_1
"""

        return self.execute_tcl("create_prj.tcl", cmd)

    def gen_bitstream(self):
        project_path = os.path.join(self.path_dir['temp_path'], self.project_name, f"{self.project_name}.xpr")
        
        cmd = f"""
# Open project
open_project {project_path}

# Synthesize design
reset_run synth_1
launch_runs synth_1 -jobs {self.parallel_jobs}
wait_on_run synth_1

# Check synthesis status
set synth_status [get_property STATUS [get_runs synth_1]]
if {{$synth_status != "synth_design Complete!"}} {{
    puts "ERROR: Synthesis failed with status: $synth_status"
    exit 1
}}

# Implement design
launch_runs impl_1 -jobs {self.parallel_jobs} -to_step write_bitstream
wait_on_run impl_1

# Check implementation status
set impl_status [get_property STATUS [get_runs impl_1]]
if {{$impl_status != "write_bitstream Complete!"}} {{
    puts "ERROR: Implementation failed with status: $impl_status"
    exit 1
}}

# Copy bitstream to output
file copy -force {os.path.join(self.path_dir['temp_path'], self.project_name, f"{self.project_name}.runs/impl_1/*.bit")} {os.path.join(self.path_dir['output_path'], f"{self.project_name}.bit")}

# Export hardware for PetaLinux (for Zynq designs)
"""
        if self.use_block_design:
            xsa_output = os.path.join(self.path_dir['output_path'], f"{self.project_name}.xsa")
            cmd += f"""
# Export hardware with bitstream
write_hw_platform -fixed -include_bit -force -file {xsa_output}
puts "INFO: Hardware exported to {xsa_output}"
"""

        cmd += f"""
puts "INFO: Build completed successfully!"
"""
        return self.execute_tcl("run_synthesis.tcl", cmd)

    def export_hardware(self):
        """Export XSA file for PetaLinux"""
        if not self.use_block_design:
            print("WARNING: Export hardware only applicable for Zynq block designs")
            return False
            
        project_path = os.path.join(self.path_dir['temp_path'], self.project_name, f"{self.project_name}.xpr")
        xsa_output = os.path.join(self.path_dir['output_path'], f"{self.project_name}.xsa")
        
        cmd = f"""
open_project {project_path}
write_hw_platform -fixed -include_bit -force -file {xsa_output}
puts "INFO: Hardware platform exported to {xsa_output}"
"""
        return self.execute_tcl("export_hw.tcl", cmd)

        
if __name__ == "__main__":
    # Example: Build Zynq project with block design
    vt = vivado_tcl(
        top="zynq_dual_cam_top.sv",
        device_part="xczu2cg-sfvc784-2-i",
        project_name="dual_cam",
        use_block_design=True,
        bd_tcl_file=os.path.join(os.path.dirname(__file__), "..", "src", "bd", "create_zynq_bd.tcl"),
        parallel_jobs=12
    )
