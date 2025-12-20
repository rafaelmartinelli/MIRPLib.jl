module MIRPLib

import Base: show

export MIRP, loadMIRP, Instance
export Port, Class, Vessel, Metadata

const all_instances_file = "All_data_format_only_files"
const mirplib_url = "https://mirplib.scl.gatech.edu/sites/default/files/" * all_instances_file * ".zip"

using ZipFile
using Downloads

include("Data.jl")
include("Instance.jl")
include("Download.jl")
include("Loader.jl")

for inst in instances(Instance)
    @eval export $(Symbol(inst))
end

end
