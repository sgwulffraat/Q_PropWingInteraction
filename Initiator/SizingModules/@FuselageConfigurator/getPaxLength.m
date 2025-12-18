function [pax,length] = getPaxLength(obj,nonEC)
%UNTITLED2 Summary of this function goes here
%   Detailed explanation goes here
    pax = nonEC.nPax;
    rowlength = nonEC.seatingDim(3);
    length = (pax/sum(nonEC.seatingArr))*rowlength;
end

