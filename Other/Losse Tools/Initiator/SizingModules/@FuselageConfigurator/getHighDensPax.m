function [ highDensPax ] = getHighDensPax(obj,Cab)
%UNTITLED Summary of this function goes here
%   Detailed explanation goes here

%if multi class and remaining payload (to not exceed max structural payload) -> try high-density configuration
remPayload = obj.Controller.Aircraft.Requirements.CargoMass;
%deduct luggage
remUsable = remPayload - Cab.NumPax * obj.Controller.Settings.luggagemass;

%multiclass
cls = fieldnames(Cab.Classes);

myClasses = Cab.Classes;

%if true, then possibility for a high-density layout
if remUsable >0 && length(cls) >1
    nonEC = rmfield(myClasses,'EC');
    cls2 = fieldnames(nonEC);
    pax = zeros(length(cls2));
    floorlength = zeros(length(cls2));
    for i=1:length(cls2)
        [pax(i),floorlength(i)] = obj.getPaxLength(nonEC.(cls2{i}));
    end
    %number of substituions (1-1 for all nonEC classes)
 %   substitutePax = sum(pax);
                  
    %maxnumber of EC rows that can fit here
%     rows = floor(floorlength./(30*0.0254));
    rows = floor(floorlength./Cab.Classes.('EC').seatingDim(3));

    extraPaxMax = sum(rows)*sum(Cab.Classes.('EC').seatingArr);
    extraPaxMax = sum(extraPaxMax);
    if extraPaxMax*(obj.Controller.Settings.luggagemass + obj.Controller.Settings.paxmass) > remUsable
        extraPaxMax = floor(remUsable/(obj.Controller.Settings.luggagemass + obj.Controller.Settings.paxmass));
    end
    [paxEC,~] = obj.getPaxLength(Cab.Classes.('EC'));
    highDensPax = paxEC + extraPaxMax;
    
else
    highDensPax = Cab.NumPax;
end
    highDensPax;
end

