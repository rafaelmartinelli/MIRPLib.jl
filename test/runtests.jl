using MIRPLib
using Test

@testset "Instance" begin
    data = loadMIRP(:LR1_1_DR1_3_VC1_V7a, 60)
    
    @test data isa MIRP
    @test data.name == "LR1_1_DR1_3_VC1_V7a"
    @test data.metadata.n_ports == length(data.ports)
    @test data.metadata.n_vessels == length(data.vessels)
    @test length(data.classes) == data.metadata.n_vessel_classes
    @test size(data.distances) == (data.metadata.n_ports, data.metadata.n_ports)
    @test length(data.load_ports) + length(data.unload_ports) == length(data.ports)

    @test_nowarn println(data)
    @test_nowarn println(data.ports[1])
    @test_nowarn println(data.classes[1])
    @test_nowarn println(data.vessels[1])
end

@testset "Dummy Port" begin
    dummy = Port(1, "Dummy")

    @test dummy isa Port
    @test dummy.id == 1
    @test dummy.name == "Dummy"

    @test dummy.type == :none
    @test dummy.Δ == 0
    @test dummy.region_id == 0
    @test dummy.x == 0.0
    @test dummy.y == 0.0
    @test dummy.fee == 0.0
    @test dummy.berth_limit == 0
    @test dummy.max_amt == 0
    @test dummy.min_amt == 0
    @test dummy.capacity == 0
    @test dummy.inventory == 0
end
