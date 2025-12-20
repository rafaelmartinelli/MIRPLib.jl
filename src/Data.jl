struct Port
    id::Int64 # j
    name::String
    type::Symbol # :loading or :unloading
    Δ::Int64 # Δⱼ: an indicator parameter taking value +1 if j ϵ Jₚ and -1 if j ϵ J_C
    region_id::Int64 # r: 1 loading and 2 unloading
    x::Float64 # xⱼ
    y::Float64 # yⱼ
    fee::Float64 # πⱼ
    berth_limit::Int64 # Bⱼ: number of berths (berth limit) at port j ϵ J
    max_amt::Int64 # Fⱼₜmax: maximum amount of product that can be loaded/discharged at port j ϵ J from a single vessel in time period t ϵ T
    min_amt::Int64 # Fⱼₜmin: minimum amount of product that can be loaded/discharged at port j ϵ J from a single vessel in time period t ϵ T
    capacity::Int64 # Sⱼₜmax: capacity at port j ϵ J in time period t ϵ T
    inventory::Int64 # Sⱼ₀: initial inventory at port j ϵ J
    rates::Vector{Int64} # Approximate average rate of production/consumption over 360 periods. The true average depends on the number of time periods considered in the planning horizon.
    prices::Vector{Float64} # Revenue
end

function Port(id::Int64, name::String)
    return Port(id, name, :none, 0, 0, 0.0, 0.0, 0.0, 0, 0, 0, 0, 0, Int64[], Float64[])
end

function Base.show(io::IO, port::Port)
    print(io, "P(", port.id, ")")
end

abstract type AbstractVessel end

struct Class{T <: AbstractVessel}
    id::Int64 #vc
    name::String
    capacity::Int64 # Qvc capacity of vessel v ϵ V
    speed::Float64 # σvckn
    travel_cost_km::Float64 # Cvckm
    discount_empty::Float64 #γvc
    vessels::Vector{T}
    travel_times::Matrix{Int64}
end

function Base.show(io::IO, class::Class)
    print(io, "C(", class.id, ")")
end

struct Vessel <: AbstractVessel
    id::Int64 # v
    name::String
    class::Class # vc
    inventory::Int64 # sᵥ, 0 initial inventory on vessel v ϵ V
    initial_port::Port # j
    first_time::Int64 # τᵥ₀
end

function Base.show(io::IO, vessel::Vessel)
    print(io, "V(", vessel.id, ")")
end

struct Metadata
    n_periods::Int64
    n_commodities::Int64

    n_ports::Int64
    n_ports_per_region::Vector{Int64}

    n_load_regions::Int64 # RP
    n_unload_regions::Int64 # RC
    n_ports_per_load_region::Vector{Int64}
    n_ports_per_unload_region::Vector{Int64}

    n_vessels::Int64
    n_vessel_classes::Int64
    n_vessels_per_class::Vector{Int64}

    hours_per_period::Float64
    spot_market_price::Float64
    spot_market_discount::Float64
    attempt_cost::Float64 # Only for Group 1
    reward_finishing_early::Float64
    single_period_alpha_slack::Float64
    cumulative_alpha_slack::Float64 # Only for Group 1
end

struct MIRP
    name::String
    type::Symbol
    metadata::Metadata

    ports::Vector{Port}
    load_ports::Vector{Port}
    unload_ports::Vector{Port}

    classes::Vector{Class}
    vessels::Vector{Vessel}

    distances::Matrix{Float64}

    lb::Float64
    ub::Float64
end

function Base.show(io::IO, data::MIRP)
    print(io, "MIRP $(data.name)")
    print(io, " (H = $(data.metadata.n_periods), P = $(data.metadata.n_ports), V = $(data.metadata.n_vessels), [$(data.lb), $(data.ub)])")
end
