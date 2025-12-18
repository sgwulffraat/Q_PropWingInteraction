function Results = getFurnishingWeight(obj,Method,OperationalItemsResults)
% Function determining the furnishing weight using either Raymer, GD
% or Torenbeek. (D. Decloedt,2015)

% Hardcoded values
Nfdc = 2;                                                                   % Number of flightdeckcrew is assumed to be 2
RegionalTransportRangeLimit = 800;                                         % Aircraft with a range below 1500 nmi will be considered regional transport
VeryLongRangeTreshold = 5000;                                               % Aircraft with a range above 5000 nmi will be considered very long range
% mediumHaulTreshold = 3000;

% Call Fuselage
FuselagePart = obj.Aircraft.findPart('Fuselage');

totarea = 0;
cgA = 0;
% Determine fuselage CG
for i = 1:length(FuselagePart.Cabins)
    cabin = FuselagePart.Cabins{i};
    totarea = totarea + cabin.FloorArea;
    cgA = cgA + (calcCG(cabin.x,cabin.w) + cabin.Position(1)) * cabin.FloorArea;
end
FuselageCG = cgA / totarea;

% Variables
Nc = obj.Controller.getSetting('NumberOfCrew');                             % Number of crew
Ncc = Nc-Nfdc;                                                              % Number of cabin crew
Npax = obj.Aircraft.Requirements.MaxPax;                                       % Number of passengers
Pc = obj.Controller.getSetting('FWEMaximumCabinDifferentialPressure');      % Maximum cabin pressure [psi]
R = km2nm(obj.Controller.Aircraft.Requirements.Range);                      % Range [nm]
Sf = m2ft(FuselagePart.surfaceArea,2);                                      % Fuselage Wetted Area [ft^2]
Wc = kg2lb(obj.WeightResults.HarmonicMission.PLM);                          % Maximum Cargo mass, assumed to be the payload mass [lbs]
Wdg = kg2lb(obj.WeightResults.HarmonicMission.MTOM);                        % Gross design mass [lbs]
% DEM = kg2lb(obj.WeightResults.HarmonicMission.ZFM-obj.WeightResults.HarmonicMission.PLM-GeometryEstimation.sumMassesCG(OperationalItemsResults).Mass);


if R <= RegionalTransportRangeLimit                                         % Food provision factor for GD-method
    Kbuf = 1.02;
elseif R > VeryLongRangeTreshold
    Kbuf = 5.68;
else
    Kbuf = 3.35;                                                            % If neither case, the average is assumed
end
if strcmp(obj.Aircraft.Type,'Bizjet') == 1                                  % Lavatory factor for GD-method
    Klav = 3.90;
elseif R <= RegionalTransportRangeLimit && ~strcmp(obj.Aircraft.Type,'Bizjet') == 1
    Klav = 0.31;
else
    Klav = 1.11;
end
% Engines     = obj.Aircraft.findPart('Engine',true);
% nonElectEngines = Engines(cellfun(@(en) ~isempty(strfind(en.Motor(1).Type,'Turbine')),Engines));

% if strcmpi(obj.Aircraft.Type,'BlendedWingBody')
%     Vpr = FuselagePart.Surface.Center.volume;
% else
%     Vpr = m2ft(FuselagePart.Volume,3);                        % Volume of fuselage (pressurized)  
% end

% cargoBays = FuselagePart.CargoBays;
% Vch = 0;
% Sch = 0;
% Scf = 0;
% noToilets = 0;
% galleyArea = 0;
% for idx = 1:length(cargoBays)
%     Vch = m2ft(cargoBays{idx,1}.BulkVolume,3) + Vch;
%     Sch = m2ft(cargoBays{idx,1}.FloorArea,2) + Sch;
% end
% cabins = FuselagePart.Cabins;
% for idx = 1: length(cabins)
%     Scf = Scf + m2ft(cabins{idx,1}.FloorArea,2);
%     classNames = fieldnames(cabins{idx,1}.Classes);
%     for jdx = 1: length(classNames)
%         noToilets = noToilets + cabins{idx,1}.Classes.(classNames{jdx}).Lavatory.N_lav;
%         galleyArea = galleyArea + m2ft(cabins{idx,1}.Classes.(classNames{jdx}).Galley.Area,2);
%         seatingArr(idx).(classNames{jdx}).seatingArr = cabins{idx,1}.Classes.(classNames{jdx}).seatingArr;
%         paxPerClass(idx).(classNames{jdx}).classPax = cabins{idx,1}.Classes.(classNames{jdx}).nPax;
%     end 
% end
% Furnishing Weight
switch Method
    case 'Raymer'
        Results.Mass =  lb2kg(0.0577*Nc^0.1*Wc^0.393*Sf^0.75);
        Results.CG = [FuselageCG 0 0];
    case 'GD'
        Results.Mass = lb2kg(55*Nfdc+32*Npax+15*Ncc+ ...
            Klav*Npax^1.33+Kbuf*Npax^1.12+109*(Npax*(1+Pc)/100)^0.505+...
            0.771*(Wdg/1000));
        Results.CG = [FuselageCG 0 0];
    case 'Torenbeek'
        Wzf = kg2lb(obj.WeightResults.HarmonicMission.ZFM);
        Results.Mass = lb2kg(0.211*(Wzf)^0.91);
        
%         %firedet
%         if isempty(nonElectEngines{1}.Thrust)
%             %regional turboprop
%             fireDet = lb2kg(0.0030*Wdg);
%             kfd = 16;
%             kfc = 0.135;
%             ksp = 0.14;
%             fsp = 1.14;
%         else
%             fireDet = lb2kg(0.0012*Wdg);
%             kfd = 29;
%             kfc = 0.18;
%             ksp = 0.3;
%             fsp = 1.07;
%         end
%         %escape provision
%         escapeProv = lb2kg(1*Npax);
%         %Oxygen
%         if R <= RegionalTransportRangeLimit
%             oxygen = lb2kg(30+1.2*Npax);
%             toilet = 85;
%         else
%             if R <= mediumHaulTreshold
%                 toilet = 165;
%             else
%                 toilet = 300;
%             end
%             oxygen = lb2kg(40+2.4*Npax);
%         end
%         if R <= RegionalTransportRangeLimit
%             %1 seat, 2 seats, 3 seats, per class
%             seatWeight = [40 60 80;22 42 64;20 39 60; 17 29 50;];
%         elseif R <= mediumHaulTreshold
%             seatWeight = [40 60 80;22 42 64;20 39 60; 20 39 60;];
%         else
%             seatWeight = [47 70 112; 30 56 78; 24 47 66; 24 47 66;];
%         end
%             
%         %passenger accomodation
%         
%         %per class, per type
%         classNamesGen = {'FC' 'BC' 'ECP' 'EC'};
%         seatCabin = zeros(length(cabins),1);
%         for jdx = 1:length(cabins)
%             classNames = fieldnames(seatingArr(idx));
%             seatRows = zeros(length(classNames),1);
%             for kdx = 1:length(classNames)
%                 className = classNames{kdx};
%                 classIdx = find(strcmp(classNamesGen,className));
%                 seatsInClass = seatingArr.(className).seatingArr; %seat array               
%                 paxInClass = paxPerClass(jdx).(className).classPax; %array
%                 noRows = ceil(paxInClass/sum(seatsInClass));
%                 currentSeatRows = zeros(length(seatsInClass),1);
%                 for ydx = 1:length(seatsInClass)
%                     noSeat = seatsInClass(ydx);
%                     if noSeat > 3
%                         noSeat = ceil(noSeat/2);
%                     end
%                     currentSeatRows(ydx) = seatWeight(classIdx,noSeat)*noRows;
%                 end
%                 seatRows(kdx) = sum(currentSeatRows);
%             end
%             seatCabin(jdx) = sum(seatRows);
%         end       
%         %check seat weights with manufacturer!
%         seatmasses = lb2kg(sum(seatCabin));               
%         
%         floorCovering = lb2kg(kfc * Scf^1.15);
%         %this relation (soundproof) gives very large masses!!
%         soundProof = lb2kg(ksp * Vpr^fsp);
%         lavatories = noToilets*lb2kg(toilet);
%         %no galleys equal to galley area in m^2; with average weight of galleys
%         %from torenbeek 
%         noGalley = ft2m(galleyArea,2);
%         galleys = lb2kg( noGalley * (250+100+65)/3);
%         paxCabAccom = floorCovering + soundProof + lavatories + galleys + seatmasses;
%         
%         %cargo deck
%         cargoAccom = lb2kg(0.08 * Vch + 2.8*Sch);
%         %flight deck
%         flightDeckAccom = lb2kg(kfd * DEM^0.285);
%         
%         emergencyEqui = fireDet + escapeProv + oxygen; %fixed oxygen already in fixed equipment
%         Results.Mass = flightDeckAccom + paxCabAccom + cargoAccom + emergencyEqui;
        Results.CG = [FuselageCG 0 0];
end
end