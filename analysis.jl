using CSV
using DataFrames
using CairoMakie
using Statistics

#importing our data with the measurements
function mydata()
    CSV.read("resulim", DataFrame)
end


## this function takes an initital dataframe in
## the form of mydata() and returns a dataframe with totals for bins
function addTotal(dataframe::DataFrame)

    function nametotal(x)
        "total"
    end
    
    tot = combine(groupby(dataframe, [:type, :image]),
            :count => sum,
            :bin => nametotal,
            Not([:bin, :count]).=>x->x[1], #in all other columns keep the first element
                  renamecols=false)
    [dataframe; tot]
end


## takes as input a dataframe like mydata()
## and adds a column with the pergfp percentage of counts
function addPerGfp(dataframe::DataFrame)
    
    function pergfp(x)
        x/maximum(x)*100
    end
    
    transform(groupby(dataframe, [:bin, :image]),
            :count => pergfp => :pergfp)
end

## takes as input a dataframe like mydata()
## and adds a column with the distribution of counts in bins
function addDistr(dataframe::DataFrame)

    function distr(x)
        x/sum(x)*100
    end

    transform(groupby(dataframe, [:type, :image]),
              :count => distr => :distribution)
end

## this function takes a vector of the form ["bin1", "bin1", "bin2", ....]
## and transforms the corresponding numeric vector
## bin1 => 1, bin2 =>2, bin3=>3, total=>4 etc
function binsToNumeric(bins)
    binDict = Dict(b=>i for (i,b) in enumerate(sort(unique(bins))))
    [binDict[bin] for bin in bins]
end


## this function takes as input a vector of conditions (["gfp", "ofd1", "ofd1", "shr1", "gfp", ....])
## and returns the corresponding numeric vector assigning numbers to conditions according
## to given order (a vector with unique values of conditions in a specific order)
function conditionsToNumeric(conditions, order)
    if Set(conditions) != Set(order)
        error("the conditions in order do not match the conditions of the data")
    end
    conDict = Dict(c=>i for (i,c) in enumerate(order))
    [conDict[condition] for condition in conditions]
end

## this function calculates the position for the points and the bars in the plot
## it takes as input a dataframe
## the dataframe must contain a column named :bin and a column named :condition
## it outputs the x coordinates for the points (it is assumed that every bar has a distance 1 from the next)
function xposition(dataframe::DataFrame, order)
    b = binsToNumeric(dataframe.bin)
    c = conditionsToNumeric(dataframe.condition, order)
    return (b.-1).*(length(unique(c))+1).+c
end


## a simple function that takes as input a numerical vector
## and calculates the standard error of this vector
function mysterr(x)
    std(x)/sqrt(length(x))
end

##this function takes a dataframe with a column named bin, a column named condition
## and the name of a  numerical column of this dataframe as arguments
## it summarises the mean for each group of bins and conditions
## returning a smaller dataframe
function meanDataframe(dataframe::DataFrame, colum)
    combine(groupby(dataframe, [:bin, :condition]),
            colum => mean => :mean,
            colum => mysterr => :sterr)
end

## this function takes as input a dataframe
## the dataframe must contain a column named bin, a column named condition, a numerical colum whose name is given as argument
## and the order of the conditions
## it creates a plot of the data
function myplot(dataframe::DataFrame,colum, order)
    md = meanDataframe(dataframe, colum)
    fig = Figure()
    ax = Axis(fig[1,1])    
    scatter!(ax, xposition(dataframe, order),
             dataframe[:,colum],
             color=conditionsToNumeric(dataframe.condition, order))
    barplot!(ax, xposition(md, order),
             md.mean,
             color=conditionsToNumeric(md.condition, order))
    errorbars!(ax, xposition(md, order),
               md.mean,
               md.sterr,
               color=conditionsToNumeric(md.condition, order),
               whiskerwidth=10)
    fig
end
