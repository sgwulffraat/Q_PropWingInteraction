function [results, wingGroup] = getHybridElectricItems(obj)
%calculate rough approximate cable weight, delta in x,y,z between motors
%and generators
Engines     = obj.Aircraft.findPart('Engine',true);
nonElectEngines = Engines(cellfun(@(en) ~isempty(strfind(en.Motor(1).Type,'Turbine')),Engines));
electroMotors = Engines(cellfun(@(en) ~isempty(strfind(en.Motor(1).Type,'Electric')),Engines));
generators = nonElectEngines(cellfun(@(en) ~isempty(strfind(en.Motor(2).Type,'Generator')),nonElectEngines));

enginesOneSide = nonElectEngines(cellfun(@(en) (en.Position(2) > 0),nonElectEngines));
generatorsOneSide = generators(cellfun(@(gen) (gen.Position(2) > 0),generators));
emotorsOneSide = electroMotors(cellfun(@(gen) (gen.Position(2) > 0),electroMotors));

%in case of a BLI fan, only one in the center - route one path to xyz
%engine
%consider deltaY the total cable length in the wing
deltaY = 0;
if strcmpi(obj.Controller.getSetting('AeroPropModel'),'BLI') || strcmpi(obj.Controller.getSetting('AeroPropModel'),'BLIandLLM')
   BLIfan = electroMotors{cellfun(@(en) ~isempty(strfind(en.Location,'Fuselage')),electroMotors)};
   deltas = zeros(length(enginesOneSide),3);
   for idx = 1:length(enginesOneSide)
       deltas(idx,:) = abs(BLIfan.Position - enginesOneSide{idx}.Position);
       deltaY = deltaY + deltas(idx,2);
   end
   deltaY = deltaY*2;
   %times two, because two sides
   totalLength = 2*sum(sum(deltas));
  
%connect x,y,z of all electro motors on one half of the plane, to
%generators on the same side
else   
    subLength = zeros(length(generatorsOneSide),1);
    for jdx=1:length(generatorsOneSide)
        deltas = zeros(length(emotorsOneSide),3);
        generatorOneSide = generatorsOneSide{jdx};
        for idx = 1:length(emotorsOneSide)
            deltas(idx,:) = abs(generatorOneSide.Position - emotorsOneSide{idx}.Position);
        end
        subLength(jdx) = sum(sum(deltas));
    end
    %times two, because two sides
    totalLength = sum(subLength)*2;
    %only wing distributed modeled for now
    deltaY = totalLength;
end

%power over cable
motorpowers = sum(cellfun(@(en) en.Power, electroMotors));
%average power over cable
powerOverCable = motorpowers/length(generators)/length(electroMotors);

%cables weight per meter - Based on Vratny PhD thesis
%aluminium cable; 1kV AC?
I = powerOverCable/3000;
%from phd stückl:
A_cop = (0.0144 * I^ 1.4642);
% A_Alu = (0.02098 * I^ 1.46349);
% m_Alu = A_Alu * 2700; %per meter
%XLPE 923 kg/m^3
%assume r_ins = r_cond
% r_ins = sqrt(1.1*A_Alu/pi);
% r_tot = r_ins + r_ins;
% m_ins = (r_tot^2 - r_ins^2)*pi*923; %per meter

% cableMassPerMeter = m_Alu + m_ins;

%RADOX® screened battery cable
%(FHLR91XC13X and FHLR4GC13X)
%Huber and Suhner
%150 mm^2 = 177 kg/100 m max
%y = 1.1721x + 3.5829 R² = 0.9996

%FLAMEX SI EN 50382-2 Type FXZ 
%y = 11.044x + 58.196R² = 0.9646
cableMassPerMeter = (11.044*A_cop + 58.196)/1000; %per meter for A in mm^2

%FLAMEX unsheated
%y = 9.0539x + 108.2 R² = 0.9983



%three cables per motor + redundancy
inWing = 2*3*(deltaY);
inFuselage = 2*3*(totalLength - deltaY);

wingGroup = struct();
wingGroup.hybridElectCable.Mass = inWing*cableMassPerMeter;
%CG for now in 0 0 0 
%redistribution in weight distribution
wingGroup.hybridElectCable.CG = [0 0 0];
results.hybridElectFuseCable.Mass = inFuselage*cableMassPerMeter;
results.hybridElectWingCable.Mass = inWing*cableMassPerMeter;
results.hybridElectFuseCable.CG = [0 0 0];
results.hybridElectWingCable.CG = [0 0 0];

end