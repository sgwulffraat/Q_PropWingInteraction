function [results] = calculateReserveFuel(obj,missionSpec,missionFuel,totalStruct)

ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);
dragPolar = obj.PerformanceData.dragPolar;
SFC = obj.PerformanceData.SFC;
cruiseSpeed = obj.PerformanceData.cruiseSpeed;

planform = obj.Aircraft.Reference.Area;

FFDescent = obj.Controller.getSetting('FFDescent');

W2 = ((obj.WeightResults.(totalStruct).OEM + missionSpec.PayloadMass)/FFDescent) * ATM.Gravity;

% Reserve fuel fraction
if isfield(obj.Aircraft.Requirements,'resFuelFrac')
    fractionReserveFuel = obj.Aircraft.Requirements.resFuelFrac * missionFuel;
else
    fractionReserveFuel = 0;
end

W = W2 + fractionReserveFuel * ATM.Gravity;

% Loiter
if isfield(obj.Aircraft.Requirements,'LoiterTime')
    if isfield(obj.WeightResults.(totalStruct),'LoiterFM')
        previousLoiterFM = obj.WeightResults.(totalStruct).LoiterFM;
    else
        previousLoiterFM = obj.WeightResults.(totalStruct).MTOM * obj.WeightResults.FuelFractions.FFMission * obj.WeightResults.FuelFractions.ffLoiter;
    end
    % assume loiter at (L/D)max
    CL = sqrt(dragPolar(2)/dragPolar(1));
    LoiterATM = Atmosphere(ft2m(obj.Controller.getSetting('AltitudeLoiter')));
    Wend = W;
    Wbegin = W + previousLoiterFM * ATM.Gravity;
    V = sqrt(mean([Wend Wbegin])/(0.5*LoiterATM.Density*planform*CL));
    loiterDistance = obj.Aircraft.Requirements.LoiterTime * 60 * V;
    rangeFun = @(Wi) evalRange(Wi,Wend,SFC,dragPolar,planform,V,LoiterATM.Density) - loiterDistance;
    Wbegin = fzero(rangeFun,Wbegin);
    loiterFuel = (Wbegin-Wend)/LoiterATM.Gravity;
else
    loiterFuel = 0;
end

W = W + loiterFuel * ATM.Gravity;

% Diversion
if isfield(obj.Aircraft.Requirements,'DivRange')
    if isfield(obj.WeightResults.(totalStruct),'LoiterFM')
        previousDiversionFM = obj.WeightResults.(totalStruct).DiversionFM;
    else
        previousDiversionFM = obj.WeightResults.(totalStruct).MTOM * obj.WeightResults.FuelFractions.FFMission * obj.WeightResults.FuelFractions.ffDiversion;
    end
    Wend = W;
    Wbegin = W + previousDiversionFM * ATM.Gravity;
    rangeFun = @(Wi) evalRange(Wi,Wend,SFC,dragPolar,planform,cruiseSpeed,ATM.Density) - obj.Aircraft.Requirements.DivRange*1000;
    Wbegin = fzero(rangeFun,Wbegin);
    diversionFuel = (Wbegin-Wend)/ATM.Gravity;
else
    diversionFuel = 0;
end

W = W + diversionFuel * ATM.Gravity;

% Extension
if isfield(obj.Aircraft.Requirements,'ExtensionTime')
    if isfield(obj.WeightResults.(totalStruct),'LoiterFM')
        previousExtensionFM = obj.WeightResults.(totalStruct).ExtensionFM;
    else
        previousExtensionFM = obj.WeightResults.(totalStruct).MTOM * obj.WeightResults.FuelFractions.FFMission * obj.WeightResults.FuelFractions.ffExtension;
    end
    Wend = W;
    Wbegin = W + previousExtensionFM * ATM.Gravity;
    extensionDistance = obj.Aircraft.Requirements.ExtensionTime*60*cruiseSpeed;
    rangeFun = @(Wi) evalRange(Wi,Wend,SFC,dragPolar,planform,cruiseSpeed,ATM.Density) - extensionDistance;
    Wbegin = fzero(rangeFun,Wbegin);
    extensionFuel = (Wbegin-Wend)/ATM.Gravity;
else
    extensionFuel = 0;
end

reserveFuel = loiterFuel + extensionFuel + diversionFuel + fractionReserveFuel;

results.reserveFuel = reserveFuel;
results.loiterFuel = loiterFuel;
results.extensionFuel = extensionFuel;
results.diversionFuel = diversionFuel;
results.fractionReserveFuel = fractionReserveFuel;

end