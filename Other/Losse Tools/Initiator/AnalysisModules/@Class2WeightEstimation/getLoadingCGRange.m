function [CGground,CGfly,h,EndCG,CGFuelFit, CGlimits] = getLoadingCGRange(obj,startM,startCG,Pax,Cargo,Fuel,SeatData,CargoData,FuelCG,CGHandle,PlotColour)
%GETLOADINGCGRANGE


%-% Addition of operational limits of the aircraft in flight
%   Tom Schouten 2017
%   This limits the c.g. range a couple percent for most configurations
%   Therefore limiting the required range in the X-plot sizing for HSE
%   Implemented for tail-mounted propeller engines
%   Note that this implementation of the c.g. limit is arbitrary, a more
%   detailed study can be performed to increase the limits applicability
OperCGLimits = obj.Controller.getSetting('OperationalLimits');

if strcmpi(obj.Aircraft.Type, 'BlendedWingBody')
    [MAC,LEMAC] = obj.Aircraft.Parts.MainWing.meanAeroChord(true);
else
    [MAC,LEMAC] = obj.Aircraft.Parts.MainWing.meanAeroChord;
end

% MAC Location and size


PaxMass = obj.Controller.getSetting('PaxMass');

%% Payload Loading
CGforePax = []; CGaftPax = []; CGforeCargo = []; CGaftCargo = [];
MassForePax = []; MassAftPax = []; MassForeCargo = []; MassAftCargo = [];

if Pax ~= 0
    if PaxMass*length(SeatData{1}(:,1)) ~= Pax*PaxMass
        error('Passengers do not fit the assigned seats in pax loading')
    end
    % Passenger loading from fore and aft in X direction
    MassForePax = (startM + cumsum(ones(Pax,1))*PaxMass);
    CGforePax = (cumsum(PaxMass*SeatData{1}(:,1))+startM*startCG(1))./ MassForePax;
    MassAftPax = (startM + cumsum(ones(Pax,1))*PaxMass);
    CGaftPax = (cumsum(PaxMass*SeatData{2}(:,1))+startM*startCG(1))./ MassAftPax;
    % Final Pax CG Z direction
    PaxCGz = (sum(SeatData{1}(:,2))*PaxMass + startM*startCG(3))/(MassForePax(end));
    CargoStartCG = CGforePax(end);
    CargoStartM = MassForePax(end);
else
    CargoStartCG = startCG(1);
    CargoStartM = startM;
    PaxCGz = startCG(3);
end

if Cargo ~= 0
    % Cargo loading from fore and aft in X direction
    MassForeCargo = cumsum(ones(length(CargoData{1}),1).*CargoData{3})+CargoStartM;
    CGforeCargo = (cumsum(CargoData{1}.*CargoData{3})+CargoStartM*CargoStartCG) ./ MassForeCargo;
    MassAftCargo = cumsum(ones(length(CargoData{2}),1).*CargoData{4})+CargoStartM;
    CGaftCargo = (cumsum(CargoData{2}.*CargoData{4})+CargoStartM*CargoStartCG) ./ MassAftCargo;
    % Final cargo CG Z direction
    CargoCGz = (sum(CargoData{5}.*CargoData{3})+MassForePax(end)*PaxCGz)/(MassForeCargo(end));
    PayloadMass = MassForeCargo(end);
    PayloadCG = CGforeCargo(end);
    PayloadCGz = CargoCGz;
else
    PayloadMass = CargoStartM;
    PayloadCG = CargoStartCG;
    PayloadCGz = PaxCGz;
end
obj.Results.ZFM_CG = [PayloadCG 0 PayloadCGz];


%% Fuel Loading
FuelMass = (Fuel/30)*ones(1,30)';
MassFuelLoad = (cumsum(FuelMass)+PayloadMass);
CGFuelLoad = (cumsum(FuelCG(1)*FuelMass) + PayloadCG*PayloadMass)./MassFuelLoad;
CGFuelLoadZ = (FuelCG(3)*Fuel+PayloadCGz*PayloadMass)/(Fuel+PayloadMass);

% Make a fit for the shift in fuel CG that will be used to trim the AC during flight
% (only the shift in X)
warning('off','curvefit:fit:equationBadlyConditioned')
CGFuelFit = fit(MassFuelLoad-PayloadMass,CGFuelLoad,'poly3');
warning('on','curvefit:fit:equationBadlyConditioned')

%% Final Aircraft CG shift

CGminGround = min([PayloadCG; CGforePax; CGforeCargo; CGFuelLoad]);
CGmaxGround = max([PayloadCG; CGaftPax; CGaftCargo; CGFuelLoad]);

% Logical(NaN) will return error, therefore no setting is converted to false
if isnan(OperCGLimits)     % initial check for old xml without setting present
    OperCGLimits = 0;      % no setting means no limit imposed on flying cg
end
%-% Operational limits imposed on the flying cg 
%   To do so the nodes in the c.g. shift are determined
if  logical(OperCGLimits)   % the logical check whether c.g. should be limited
    % Create two arrays for the c.g. and mass of passengers
    paxFwd = [CGforePax, MassForePax];
    paxAft = [CGaftPax, MassAftPax];
    % Create these pairs (match in c.g. and pax) to determine nodes in the
    % c.g. shift plot
    nodepairs = intersect(paxFwd,paxAft);
    [~, idx]  = max(diff(nodepairs));
    % Select only the matches in c.g. location, disregard match in pax
    nodepair  = nodepairs(1:idx);
    % Set new flight limits on the extreme nodes instead of the extreme values
    % Note: fuel and OEM are still considered in this new limit
    CGminFly = min([PayloadCG; CGFuelLoad; nodepair]);
    CGmaxFly = max([PayloadCG; CGFuelLoad; nodepair]);
else  % this is the unaffected (no limit) c.g. shift of the aircraft
    CGminFly = min([PayloadCG; CGFuelLoad; CGforePax; CGforeCargo]);
    CGmaxFly = max([PayloadCG; CGFuelLoad; CGaftPax; CGaftCargo]);
end

CGz = CGFuelLoadZ;

EndCG = [CGFuelLoad(end) 0 CGz];

CGground = [CGminGround 0 CGz; CGmaxGround 0 CGz];
CGfly  = [CGminFly 0 CGz; CGmaxFly 0 CGz];

%% Plotting

plot([(startCG(1)-LEMAC(1))/MAC; (CGforePax-LEMAC(1))/MAC],[startM; MassForePax]./1e3,PlotColour)
plot([(startCG(1)-LEMAC(1))/MAC; (CGaftPax-LEMAC(1))/MAC],[startM; MassAftPax]./1e3,PlotColour)
plot([(CargoStartCG-LEMAC(1))/MAC; (CGforeCargo-LEMAC(1))/MAC],[CargoStartM; MassForeCargo]./1e3,PlotColour)
plot([(CargoStartCG-LEMAC(1))/MAC; (CGaftCargo-LEMAC(1))/MAC],[CargoStartM; MassAftCargo]./1e3,PlotColour)

h = plot([(PayloadCG-LEMAC(1))/MAC; (CGFuelLoad-LEMAC(1))/MAC],[PayloadMass; MassFuelLoad]./1e3,PlotColour);

CGlimits.OEM        = (startCG(1)-LEMAC(1))/MAC;
CGlimits.Payload    = (PayloadCG-LEMAC(1))/MAC;
CGlimits.Fuel       = (CGFuelLoad(end)-LEMAC(1))/MAC;

end
