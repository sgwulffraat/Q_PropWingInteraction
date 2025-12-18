function [totalMass,totalCG] = sumStruct(partStruct,ignoreList)
% Sum the quantity of the valueName from a structure, ignoring the
% fieldnames contained in the ignoreList
    if nargin==1
        ignoreList = {};
    end
    Total = GeometryEstimation.sumMassesCG(partStruct,ignoreList);
    totalMass = Total.Mass;
    totalCG   = Total.CG;
end