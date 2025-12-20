function downloadFile()
    base_name = basename(mirplib_url)
    abs_file_name = joinpath(@__DIR__, "..", "data", base_name)
    try
        Downloads.download(mirplib_url, abs_file_name)
    catch
        @warn("Unable to download file $base_name from the Internet.")
        return false
    end
    return true
end
