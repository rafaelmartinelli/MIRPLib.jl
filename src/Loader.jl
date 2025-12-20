function loadMIRP(instance::Instance, n_periods::Int64)::Union{MIRP, Nothing}
    return loadMIRP(string(instance), n_periods)
end

function loadMIRP(instance::Symbol, n_periods::Int64)::Union{MIRP, Nothing}
    return loadMIRP(string(instance), n_periods)
end

function loadMIRP(instance::String, n_periods::Int64)::Union{MIRP, Nothing}
    data_path = joinpath(@__DIR__, "..", "data")
    zip_file = joinpath(data_path, all_instances_file * ".zip")

    if !isfile(zip_file) && !downloadFile()
        return nothing
    end

    zip = ZipFile.Reader(zip_file)

    type = instance[5] == 'D' ? :Group2 : :Group1
    instance_dir = joinpath(all_instances_file, "Group" * string(type == :Group1 ? 1 : 2), instance)
    instance_dir = replace(instance_dir, "\\" => "/")
    if !any(x -> startswith(x.name, instance_dir), zip.files)
        @warn("Instance $instance not found in the data zip file!")
        return nothing
    end

    return doLoadMIRP(instance, n_periods, zip, instance_dir, type)
end

function doLoadMIRP(instance::String, n_periods::Int64, zip::ZipFile.Reader, instance_dir::String, type::Symbol)::Union{MIRP, Nothing}
    position = findfirst(x -> x.name == instance_dir * "/metadata.txt", zip.files)
    if position === nothing error("Metadata file not found!") end
    metadata = loadMetadata(zip.files[position], n_periods)

    position = findfirst(x -> x.name == instance_dir * "/loading_port_data.txt", zip.files)
    if position === nothing error("Load ports file not found!") end
    load_ports = loadPorts(zip.files[position], :loading)

    position = findfirst(x -> x.name == instance_dir * "/discharge_port_data.txt", zip.files)
    if position === nothing error("Unload ports file not found!") end
    unload_ports = loadPorts(zip.files[position], :unloading)
    ports = vcat(load_ports, unload_ports)

    vessel_class_position = findfirst(x -> x.name == instance_dir * "/vessel_class_data.txt", zip.files)
    if vessel_class_position === nothing error("Vessel classes file not found!") end
    travel_times_position = findfirst(x -> x.name == instance_dir * "/travelTimes.txt", zip.files)
    if travel_times_position === nothing error("Travel times file not found!") end
    classes = loadVesselClasses(zip.files[vessel_class_position], zip.files[travel_times_position], metadata)

    position = findfirst(x -> x.name == instance_dir * "/vessel_data.txt", zip.files)
    if position === nothing error("Vessels file not found!") end
    vessels = loadVessels(zip.files[position], classes, ports)

    position = findfirst(x -> x.name == instance_dir * "/distances.txt", zip.files)
    if position === nothing error("Distances file not found!") end
    distances = loadDistances(zip.files[position], metadata)

    return MIRP(
        instance,
        type,
        metadata,
        ports,
        load_ports,
        unload_ports,
        classes,
        vessels,
        distances,
        loadBounds(instance, n_periods)...
    )
end

function loadMetadata(metadata_file::ZipFile.ReadableFile, n_periods::Int64 = 0)::Metadata
    strs = split(read(metadata_file, String))

    counter = 1

    n_commodities = 0

    n_ports = 0
    n_ports_per_region = Int64[]

    n_load_regions = 0
    n_unload_regions = 0
    n_ports_per_load_region = Int64[]
    n_ports_per_unload_region = Int64[]

    n_vessels = 0
    n_vessel_classes = 0
    n_vessels_per_class = Int64[]

    hours_per_period = 0.0
    spot_market_price = 0.0
    spot_market_discount = 0.0
    attempt_cost = 0.0
    reward_finishing_early = 0.0
    single_period_alpha_slack = 0.0
    cumulative_alpha_slack = 0.0

    while (counter <= length(strs))
        if strs[counter] == "numPeriods"
            if n_periods == 0
                n_periods = parse(Int64, strs[counter + 1])
            end
            counter += 2
        elseif strs[counter] == "numCommodities"
            n_commodities = parse(Int64, strs[counter + 1])
            @assert n_commodities == 1
            counter += 2
        elseif strs[counter] == "numLoadingRegions"
            n_load_regions = parse(Int64, strs[counter + 1])
            counter += 2
        elseif strs[counter] == "numDischargeRegions"
            n_unload_regions = parse(Int64, strs[counter + 1])
            counter += 2
        elseif strs[counter] == "numLoadingPorts"
            for p in 1:n_load_regions
                push!(n_ports_per_load_region, parse(Int64, strs[counter + 1]))
                counter += 1
            end
            counter += 1
        elseif strs[counter] == "numDischargePorts"
            for p in 1:n_unload_regions
                push!(n_ports_per_unload_region, parse(Int64, strs[counter + 1]))
                counter += 1
            end
            counter += 1
        elseif strs[counter] == "numVesselClasses"
            n_vessel_classes = parse(Int64, strs[counter + 1])
            counter += 2
        elseif strs[counter] == "numTermVesselsInClass"
            for v in 1:n_vessel_classes
                push!(n_vessels_per_class, parse(Int64, strs[counter + 1]))
                counter += 1
            end
            counter += 1
        elseif strs[counter] == "hoursPerPeriod"
            hours_per_period = parse(Float64, strs[counter + 1])
            counter += 2
        elseif strs[counter] == "spotMarketPricePerUnit"
            spot_market_price = parse(Float64, strs[counter + 1])
            counter += 2
        elseif strs[counter] == "spotMarketDiscountFactor"
            spot_market_discount = parse(Float64, strs[counter + 1])
            counter += 2
        elseif strs[counter] == "attemptCost"
            attempt_cost = parse(Float64, strs[counter + 1])
            counter += 2
        elseif strs[counter] == "perPeriodRewardForFinishingEarly"
            reward_finishing_early = parse(Float64, strs[counter + 1])
            counter += 2
        elseif strs[counter] == "constantForSinglePeriodAlphaSlack"
            single_period_alpha_slack = parse(Float64, strs[counter + 1])
            counter += 2
        elseif strs[counter] == "constantForCumulativeAlphaSlack"
            cumulative_alpha_slack = parse(Float64, strs[counter + 1])
            counter += 2
        end
    end

    n_ports = sum(n_ports_per_load_region) + sum(n_ports_per_unload_region)
    n_ports_per_region = vcat(n_ports_per_load_region, n_ports_per_unload_region)
    n_vessels = sum(n_vessels_per_class)

    return Metadata(
        n_periods,
        n_commodities,
        n_ports,
        n_ports_per_region,
        n_load_regions,
        n_unload_regions,
        n_ports_per_load_region,
        n_ports_per_unload_region,
        n_vessels,
        n_vessel_classes,
        n_vessels_per_class,
        hours_per_period,
        spot_market_price,
        spot_market_discount,
        attempt_cost,
        reward_finishing_early,
        single_period_alpha_slack,
        cumulative_alpha_slack
    )
end

function loadPort(strs, counter::Int64, type::Symbol)
    counter += 1
    name = strs[counter]
    counter += 2
    id = parse(Int64, strs[counter]) + 1
    counter += 2
    counter += 2
    region_id = parse(Int64, strs[counter]) + 1
    counter += 2
    x = parse(Float64, strs[counter])
    counter += 2
    y = parse(Float64, strs[counter])
    counter += 2
    fee = parse(Float64, strs[counter])
    counter += 2
    berth_limit = parse(Int64, strs[counter])
    counter += 2
    max_amt = parse(Int64, strs[counter])
    counter += 2
    min_amt = parse(Int64, strs[counter])
    counter += 2
    capacity = parse(Int64, strs[counter])
    counter += 2
    inventory = parse(Int64, strs[counter])
    counter += 2

    rates = Int64[]
    for _ in 1:360
        push!(rates, parse(Int64, strs[counter]))
        counter += 1
    end

    prices = Float64[]
    if type == :loading
        prices = zeros(Float64, 360)
    else
        counter += 1
        for _ in 1:360
            push!(prices, parse(Float64, strs[counter]))
            counter += 1
        end
    end

    port = Port(id, name, type, (type == :loading ? 1 : -1), region_id, x, y, fee, berth_limit, max_amt, min_amt, capacity, inventory, rates, prices)
    return port, counter
end

function loadPorts(ports_file::ZipFile.ReadableFile, type::Symbol)::Vector{Port}
    strs = split(read(ports_file, String))

    ports = Port[]

    counter = 1
    while (counter <= length(strs))
        if strs[counter] == "name"
            port, counter = loadPort(strs, counter, type)
            push!(ports, port)
        end
    end

    return ports
end

function loadTravelTimes(strs, counter::Int64, metadata::Metadata)
    travel_time = zeros(Int64, metadata.n_ports, metadata.n_ports)

    counter += metadata.n_ports + 1
    for i = 1:metadata.n_ports
        counter += 1
        for j = 1:metadata.n_ports
            travel_time[i, j] = parse(Int64, strs[counter])
            counter += 1
        end
    end

    return travel_time, counter
end

function loadVesselClasses(vessel_class_file::ZipFile.ReadableFile, travel_times_file::ZipFile.ReadableFile, metadata::Metadata)::Vector{Class}
    strs = split(read(vessel_class_file, String))
    strs2 = split(read(travel_times_file, String))
    counter2 = 4

    classes = Class[]

    counter = 1
    while (counter <= length(strs))
        if strs[counter] == "name"
            counter += 1
            name = String(strs[counter])
            counter += 2
            id = parse(Int64, strs[counter]) + 1
            counter += 2
            capacity = parse(Int64, strs[counter])
            counter += 2
            speed = parse(Float64, strs[counter])
            counter += 2
            travel_cost_km = parse(Float64, strs[counter])
            counter += 2
            discount_empty = parse(Float64, strs[counter])
            counter += 1

            travel_times, counter2 = loadTravelTimes(strs2, counter2, metadata)

            push!(classes, Class(id, name, capacity, speed, travel_cost_km, discount_empty, Vessel[], travel_times))
        else
            break
        end
    end

    return classes
end

function loadVessels(vessel_file::ZipFile.ReadableFile, classes::Vector{Class}, ports::Vector{Port})::Vector{Vessel}
    strs = split(read(vessel_file, String))

    vessels = Vessel[]

    counter = 1
    while (counter <= length(strs))
        if strs[counter] == "name"
            counter += 1
            name = strs[counter]
            counter += 2
            id = parse(Int64, strs[counter]) + 1
            counter += 2
            class_id = parse(Int64, strs[counter]) + 1
            counter += 4
            inventory = parse(Int64, strs[counter])
            counter += 2
            initial_port_name = strs[counter]
            initial_port_id = findfirst(x -> x.name == initial_port_name, ports)
            counter += 2
            first_time = parse(Int64, strs[counter]) + 1
            counter += 1

            push!(vessels, Vessel(id, name, classes[class_id], inventory, ports[initial_port_id], first_time))
            push!(classes[class_id].vessels, vessels[end])
        else
            break
        end
    end

    return vessels
end

function loadDistances(distances_file::ZipFile.ReadableFile, metadata::Metadata)::Matrix{Float64}
    strs = split(read(distances_file, String))

    distances = zeros(Float64, metadata.n_ports, metadata.n_ports)

    counter = metadata.n_ports + 4
    for i = 1:metadata.n_ports
        counter += 1
        for j = 1:metadata.n_ports
            distances[i, j] = parse(Float64, strs[counter])
            counter += 1
        end
    end

    return distances
end

function loadBounds(name::String, horizon::Int64)
    file_name = joinpath(@__DIR__, "..", "data", "bounds.txt")
    values = split(read(file_name, String))

    indexes = findall(isequal(name), values)
    for index in indexes
        if parse(Int64, values[index + 1]) == horizon
            return parse(Float64, values[index + 2]), parse(Float64, values[index + 3])
        end
    end
    return -Inf, Inf
end
