import os
import subprocess
import shutil

class vivado_tcl:
    def __init__(self, top=None, device_part=None, **kwargs):
        self.top = top
        self.device_part = device_part
        self.project_name = kwargs.get("project_name", "vivado_project")
        self.parallel_jobs = kwargs.get("parallel_jobs", 12)
        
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

        if not os.path.exists(self.path_dir['output_path']):
            os.makedirs(self.path_dir['output_path'])

        return path_dir
    
    def get_fileset(self):
        filesets = {}
        filesets["hdl_sources"] = []
        filesets["constraints"] = []

        hdl_suffix = (".v", ".sv", ".vhd", ".vhdl")
        for root, dirs, files in os.walk(self.path_dir["root_path"]):
            if "output/temp" in root:
                continue
            for file in files:
                if file.endswith(hdl_suffix):
                    filesets["hdl_sources"].append(os.path.join(root, file))
                elif file.endswith(".xdc"):
                    filesets["constraints"].append(os.path.join(root, file))

        return filesets
    
    def execute_tcl(self, tcl_name, tcl_content):
        tcl_path = os.path.join(self.path_dir["output_path"], 'tcl', tcl_name)
        if not os.path.exists(os.path.dirname(tcl_path)):
            os.makedirs(os.path.dirname(tcl_path))
        with open(tcl_path, "w") as f:
            f.write(tcl_content)
        
        try:
            subprocess.run(vivado_tcl.vivado_cmd(tcl_path), shell=True)
        except Exception as e: 
            print(e)
    
    def create_prj(self):
        hdl_sources = " ".join(self.filesets["hdl_sources"])
        constraints = " ".join(self.filesets["constraints"])
        cmd = f"""
create_project {self.project_name} {os.path.join(self.path_dir['output_path'], 'temp', self.project_name)} -part {self.device_part} -force
import_files -force -fileset sources_1 -norecurse {{{hdl_sources}}} 
import_files -force -fileset constrs_1 -norecurse {{{constraints}}} 
set_property top_file {self.top} [current_fileset] 
set_property top {''.join(self.top.split('.')[:-1])} [current_fileset]
update_compile_order -fileset sources_1
"""

        self.execute_tcl("create_prj.tcl", cmd)

    def gen_bitstream(self):
        cmd = f"""
open_project {os.path.join(self.path_dir['output_path'], 'temp', self.project_name, f"{self.project_name}.xpr")}
launch_runs synth_1 -jobs {self.parallel_jobs}
wait_on_run synth_1
launch_runs impl_1 -jobs {self.parallel_jobs} -to_step write_bitstream
wait_on_run impl_1
write_bitstream -force {os.path.join(self.path_dir['output_path'], f"{self.project_name}.bit")}

"""
        self.execute_tcl("run_synthesis.tcl", cmd)
        

        
    
if __name__ == "__main__":
    vt = vivado_tcl(
        top="dual_cam.sv",
        device_part="xczu2cg-sfvc784-2-i",
        project_name="dual_cam"
    )


    