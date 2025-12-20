using MIRPLib
using Test

@testset "MIRPLib.jl" begin
    mirp = loadMIRP(:LR1_1_DR1_3_VC1_V7a, 60)
    @test mirp isa MIRP
    @test mirp.name == "LR1_1_DR1_3_VC1_V7a"
    @test mirp.metadata.n_ports == length(mirp.ports)
    @test mirp.metadata.n_vessels == length(mirp.vessels)
    @test length(mirp.classes) == mirp.metadata.n_vessel_classes
    @test size(mirp.distances) == (mirp.metadata.n_ports, mirp.metadata.n_ports)
    @test length(mirp.load_ports) + length(mirp.unload_ports) == length(mirp.ports)
end
