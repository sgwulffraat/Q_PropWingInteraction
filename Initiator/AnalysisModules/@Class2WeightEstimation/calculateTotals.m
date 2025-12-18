function calculateTotals(obj)

% Fuel fractions
FFStartUp = obj.Controller.getSetting('FFStartUp');
FFTaxi = obj.Controller.getSetting('FFTaxi');
FFTakeoff = obj.Controller.getSetting('FFTakeoff');
FFClimb = obj.Controller.getSetting('FFClimb');
FFDescent = obj.Controller.getSetting('FFDescent');
FFPreCruise = FFTakeoff * FFClimb;

% Sum the weight results to find MTOM
% Syntax: [total] = obj.sumStruct(structure,ignoreList)
[total] = obj.sumStruct(obj.Results,{'HarmonicMissionPax','HarmonicMissionCargo'});
MTOM = total.Mass;
CG_MTOM = total.CG;

% ZFM
[total] = obj.sumStruct(obj.Results,{'MTOMMissionFuel','HarmonicMissionPax','HarmonicMissionCargo'});
missionZFM = total.Mass;
CG_ZFM = total.CG;

% OEM
% NOTE that the DryEngineWeight already includes the Fan, Motor, and
% Centerbody
[total] = obj.sumStruct(obj.Results.Parts, {'Enginecontrols', 'Starter', 'Nacelle', 'Fan', 'Motor', 'Centerbody'});
OEM = total.Mass;
CG_OEM = total.CG;

% Other masses
rampMass = MTOM / (FFStartUp * FFTaxi);
missionFuel = obj.Results.MTOMMission.MissionFM;

% DLM % MLM
DesignLandingMass = MTOM - missionFuel;
MLMratio = obj.Controller.getSetting('MaxLandingMassRatio');
if isnan(MLMratio)
    MaxLandingMass = (0.2 + 0.9 * exp(-km2nm(obj.Aircraft.Requirements.Range))) ...
        * (MTOM - missionZFM) + missionZFM;         % Torenbeek, p.275
else
    MaxLandingMass = MLMratio*MTOM;
end

initialCruiseMass = MTOM * FFClimb * FFTakeoff;
endCruiseMass = (MTOM-missionFuel)/FFDescent;

% Pax
if isfield(obj.Results,'MTOMMissionPax')
    paxTotal = obj.sumStruct(obj.Results.MTOMMissionPax);
else
    paxTotal.Mass = 0;
end

% Cargo
if isfield(obj.Results,'MTOMMissionCargo')
    cargoTotal = obj.sumStruct(obj.Results.MTOMMissionCargo);
else
    cargoTotal.Mass = 0;
end

paxM = OEM + paxTotal.Mass;
cargoM = paxM + cargoTotal.Mass;

% Create pie chart
parts = fieldnames(obj.Results.Parts);
Masses = zeros(1,length(parts));
for i = 1:length(parts)
    total = obj.sumStruct(obj.Results.Parts.(parts{i}));
    Masses(i) = total.Mass;
    labels{i} = [parts{i} ' (' num2str(round(total.Mass/MTOM*100)) '%)'];
end

if isfield(obj.Results,'MTOMMissionPax');
    total = obj.sumStruct(obj.Results.MTOMMissionPax);
    Masses = [Masses total.Mass];
    label = ['Pax (' num2str(round(total.Mass/MTOM*100)) '%)'];
    labels = [labels label];
end
if isfield(obj.Results,'MTOMMissionCargo');
    total = obj.sumStruct(obj.Results.MTOMMissionCargo);
    Masses = [Masses total.Mass];
    label = ['Cargo (' num2str(round(total.Mass/MTOM*100)) '%)'];
    labels = [labels label];
end

Masses = [Masses ...
    obj.Results.MTOMMission.TotalFM-obj.Results.MTOMMission.MissionFM ...
    obj.Results.MTOMMission.MissionFM];
label1 = ['Extra fuel (' num2str(round((obj.Results.MTOMMission.TotalFM-obj.Results.MTOMMission.MissionFM)/MTOM*100)) '%)'];
label2 = ['Mission fuel (' num2str(round(obj.Results.MTOMMission.MissionFM/MTOM*100)) '%)'];
labels = [labels label1 label2];

idx = Masses ~= 0;
Masses = Masses(idx);
labels = labels(idx);

%temporarily switch of plots
h = obj.Controller.getFigure(15);
pie(Masses,labels);
PlotTool.addPlot(h,'Pie Chart',class(obj));

ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);
dragPolar = obj.PerformanceData.dragPolar;
SFC = obj.PerformanceData.SFC;
cruiseSpeed = obj.PerformanceData.cruiseSpeed;
planform = obj.Aircraft.Reference.Area;

defaultMissionFuelMass = obj.Results.MissionFuels.(removeSpaces(obj.Aircraft.MissionRequirements.DefaultMissionName)).MissionFM;

% Harmonic fuel mass
N = length(obj.Aircraft.MissionRequirements.Mission);
PLMs = zeros(1,N);
for i = 1:N
    if isfield(obj.Aircraft.MissionRequirements.Mission{i},'MaxPayloadMass')
        PLMs(i) = obj.Aircraft.MissionRequirements.Mission{i}.MaxPayloadMass;
    else
        PLMs(i) = obj.Aircraft.MissionRequirements.Mission{i}.PayloadMass;
    end
end

maxPLM = max(PLMs);
maxFuelMass = obj.PerformanceData.maxFuelMass;
reserveFuel = obj.Results.MTOMMission.ReserveFM;
previousFuelMass = 0;
fuelError = Inf;

M1 = MTOM*FFPreCruise;
preCruiseFuel = (MTOM-M1);
W1 = M1*ATM.Gravity;

harmonicFuelMass = MTOM - OEM - maxPLM;
if harmonicFuelMass > maxFuelMass
    harmonicFuelMass = maxFuelMass;
end

while abs(fuelError) > 10
    landingMass = OEM + maxPLM + reserveFuel;
    M2 = (OEM + maxPLM + reserveFuel)/FFDescent;
    descentFuel = M2 - landingMass;
    harmonicCruiseFuelMass = harmonicFuelMass - preCruiseFuel - descentFuel - reserveFuel;
    fuelError = harmonicCruiseFuelMass - previousFuelMass;
    previousFuelMass = harmonicCruiseFuelMass;
    W2 = W1 - harmonicCruiseFuelMass*ATM.Gravity;
    R = evalRange(W1,W2,SFC,dragPolar,planform,cruiseSpeed,ATM.Density);
    mission.Range = R/1000;
    mission.PayloadMass = maxPLM;
    [harmonicReserve] = obj.calculateReserveFuel(mission,defaultMissionFuelMass,'HarmonicMission');
    reserveFuel = harmonicReserve.reserveFuel;
end

HarmonicFuel = obj.getFuel;

masses = cellfun(@(F) HarmonicFuel.(F).MaxMass,fieldnames(HarmonicFuel));
fullTankMass = sum(masses);

fuelScalingfactor = harmonicFuelMass / fullTankMass;

fuelParts = fieldnames(HarmonicFuel);
for i = 1:length(fuelParts)
    if fuelScalingfactor < 1
        HarmonicFuel.(fuelParts{i}).Mass = ...
            HarmonicFuel.(fuelParts{i}).MaxMass * fuelScalingfactor;
    else
        HarmonicFuel.(fuelParts{i}).Mass = ...
            HarmonicFuel.(fuelParts{i}).MaxMass;
    end
end

% Max fuel mass & payload
maxFuelMass = obj.PerformanceData.maxFuelMass;
reserveFuel = obj.Results.MTOMMission.ReserveFM;
previousFuelMass = 0;
fuelError = Inf;

M1 = MTOM*FFPreCruise;
preCruiseFuel = (MTOM-M1);
W1 = M1*ATM.Gravity;

while abs(fuelError) > 10
    M2 = (OEM + reserveFuel)/FFDescent;
    descentFuel = M2 - (OEM + reserveFuel);
    zeroPLMCruiseFuelMass = M1 - M2;
    if (zeroPLMCruiseFuelMass + preCruiseFuel + descentFuel + reserveFuel) > maxFuelMass
        maxCruiseFuel = maxFuelMass - preCruiseFuel - descentFuel - reserveFuel;
        maxFuelPayload = MTOM - OEM - maxFuelMass;
    else
        maxCruiseFuel = zeroPLMCruiseFuelMass;
        maxFuelPayload = 0;
    end
    
    W2 = W1 - maxCruiseFuel*ATM.Gravity;
    R = evalRange(W1,W2,SFC,dragPolar,planform,cruiseSpeed,ATM.Density);
    mission.Range = R/1000;
    mission.PayloadMass = maxFuelPayload;
    [reserve] = obj.calculateReserveFuel(mission,defaultMissionFuelMass,'HarmonicMission');
    reserveFuel = reserve.reserveFuel;
    
    maxFuel = preCruiseFuel + maxCruiseFuel + reserveFuel + descentFuel;
    fuelError = maxFuel - previousFuelMass;
    previousFuelMass = maxFuel;
end


% Ferry
ferryTOM = MTOM - maxFuelPayload;
fuelError = Inf;
fuelMass = maxCruiseFuel;

M1 = ferryTOM*FFPreCruise;
preCruiseFuel = ferryTOM*(1-FFPreCruise);

while abs(fuelError) > 10
    M2 = M1 - fuelMass;
    descentFuel = M2*(1-FFDescent);
    previousFuelMass = fuelMass;
    fuelMass = maxFuel - preCruiseFuel - descentFuel - reserveFuel;
    W1 = M1*ATM.Gravity;
    W2 = M2*ATM.Gravity;
    R = evalRange(W1,W2,SFC,dragPolar,planform,cruiseSpeed,ATM.Density);
    mission.Range = R/1000;
    mission.PayloadMass = 0;
    [reserve] = obj.calculateReserveFuel(mission,defaultMissionFuelMass,'HarmonicMission');
    reserveFuel = reserve.reserveFuel;
    fuelError = fuelMass - previousFuelMass;
end

obj.Results.MaxFuelMission.MTOM = MTOM;
obj.Results.MaxFuelMission.TotalFM = maxFuel;
obj.Results.MaxFuelMission.CruiseFM = maxCruiseFuel;
obj.Results.MaxFuelMission.PLM = maxFuelPayload;

obj.Results.FerryMission.TOM = ferryTOM;
obj.Results.FerryMission.TotalFM = preCruiseFuel + fuelMass + reserveFuel + descentFuel;
obj.Results.FerryMission.CruiseFM = fuelMass;
obj.Results.FerryMission.PLM = 0;

obj.Results.MTOMMission.MTOM = MTOM;
obj.Results.MTOMMission.CG = CG_MTOM;
obj.Results.MTOMMission.OEM = OEM;
obj.Results.MTOMMission.CG_OEM = CG_OEM;
obj.Results.MTOMMission.ZFM = missionZFM;
obj.Results.MTOMMission.CG_ZFM = CG_ZFM;
obj.Results.MTOMMission.MRM = rampMass;
obj.Results.MTOMMission.DLM = DesignLandingMass;
obj.Results.MTOMMission.MLM = MaxLandingMass;
obj.Results.MTOMMission.PLM = paxTotal.Mass + cargoTotal.Mass;
obj.Results.MTOMMission.InitialCruiseMass = initialCruiseMass;
obj.Results.MTOMMission.EndCruiseMass = endCruiseMass;

% Calculate harmonic mission masses
obj.Results.HarmonicMissionFuel = HarmonicFuel;

obj.Results.HarmonicMission = obj.Results.MTOMMission;
obj.Results.HarmonicMission.TotalFM = harmonicFuelMass;
obj.Results.HarmonicMission.CruiseFM = harmonicCruiseFuelMass;
obj.Results.HarmonicMission.PLM = maxPLM;

obj.Results.HarmonicMission.TotalFM = harmonicFuelMass;
obj.Results.HarmonicMission.MissionFM = harmonicFuelMass - harmonicReserve.reserveFuel;
obj.Results.HarmonicMission.CruiseFM = harmonicCruiseFuelMass;
obj.Results.HarmonicMission.LoiterFM = harmonicReserve.loiterFuel;
obj.Results.HarmonicMission.ExtensionFM = harmonicReserve.extensionFuel;
obj.Results.HarmonicMission.DiversionFM = harmonicReserve.diversionFuel;
obj.Results.HarmonicMission.ExtraFractionFM = harmonicReserve.fractionReserveFuel;
obj.Results.HarmonicMission.ReserveFM = harmonicReserve.reserveFuel;

% MTOM
[total] = obj.sumStruct(obj.Results,{'MTOMMissionFuel','MTOMMissionPax','MTOMMissionCargo'});
obj.Results.HarmonicMission.MTOM = total.Mass;
obj.Results.HarmonicMission.CG = total.CG;

% ZFM
[total] = obj.sumStruct(obj.Results,{'MTOMMissionFuel','MTOMMissionPax','MTOMMissionCargo','HarmonicMissionFuel'});
obj.Results.HarmonicMission.ZFM = total.Mass;
obj.Results.HarmonicMission.CG_ZFM = total.CG;

% Calculate CG shift due to loading
[CGmin,CGmax,Masses,CGs] = obj.getLoadingCGRange(OEM,CG_OEM);
[OpsBoundCGmin,OpsBoundCGmax] = obj.getOpsBoundsCG(CGmin,CGmax);

%temporarily switch of plots
% make plot
plotCGRange(obj,Masses,CGs,OEM,CG_OEM,paxM,cargoM,OpsBoundCGmin,OpsBoundCGmax);

obj.Results.MTOMMission.CGmin = CGmin;
obj.Results.MTOMMission.CGmax = CGmax;
obj.Results.MTOMMission.OpsBoundCGmin = OpsBoundCGmin;
obj.Results.MTOMMission.OpsBoundCGmax = OpsBoundCGmax;

obj.Results.HarmonicMission.OpsBoundCGmin = OpsBoundCGmin;
obj.Results.HarmonicMission.OpsBoundCGmax = OpsBoundCGmax;

end