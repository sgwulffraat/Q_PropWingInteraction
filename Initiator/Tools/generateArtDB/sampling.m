function [SampleSites, variables, fixedVals] = sampling(samplingOptions, variables, fixedVals)
% Function to create sample points and assign values to the variables at
% each of the sampling points.
% 
% Author: Arne Slingerland (2013)

algorithm = samplingOptions.algorithm;      % Sampling algorithm
PayloadRangeCase = samplingOptions.fullPayloadRangeCase;

varNames = fieldnames(variables);
varCount = length(varNames);

% Run one of the subfunctions, depending on the chosen algorithm, to
% perform the actual sampling.
switch algorithm
    case 'lhs'                                                          % LHS sampling on [0,1]^n
        sampleCount = samplingOptions.sampleCount;
        samples = lhsdesign(sampleCount,varCount);                      
    case 'lattice'                                                      % Lattice sampling
        sampleCount = samplingOptions.sampleCount;
        samples = lhsdesign(sampleCount,varCount,'smooth', 'off');
    case 'mc'                                                           % Pseudo-Monte Carlo (or pseudo-random) sampling
        sampleCount = samplingOptions.sampleCount;
        samples = rand(sampleCount,varCount);
    case 'stratmc'                                                      % Stratified Monte Carlo sampling
        binDistribution = samplingOptions.numberBins;       % Number of 'bins' along each dimension
        sampleCount = prod(binDistribution);                  % Total number of bins/samples
        
        if length(binDistribution) ~= varCount
            error('Error: numberBins has to match the number of variables')
        end
        
        varStep = 1./ binDistribution;
        ind = cell(varCount,1);
        samples = zeros(sampleCount,varCount);
        for i=1:sampleCount
            [ind{:}] = ind2sub(binDistribution,i);
            for j=1:varCount
                minVal = (ind{j} - 1) * varStep(j);
                samples(i,j) = minVal + rand * varStep(j);
            end
        end
end

% % Determine if both PLM and Range are specified:
% PayloadRangeCase = false;
% if (isfield(variables, 'Range') && isfield(variables, 'PayloadMass'))
%     PayloadRangeCase = true;
% end

SampleSites = cell(1,sampleCount);
for i=1:varCount
    if ~PayloadRangeCase || ~ismember(varNames{i}, {'Range', 'PayloadMass'})
        varMin = variables.(varNames{i}).min;
        varMax = variables.(varNames{i}).max;
        varInt = varMax - varMin;
        for j=1:sampleCount
            SampleSites{j}.(varNames{i}) = varMin + varInt * samples(j,i);
        end
    elseif strcmpi(varNames{i}, 'Range')
        RangeField = i;
    elseif strcmpi(varNames{i}, 'PayloadMass')
        PLMField = i;
    end
end

if PayloadRangeCase
    
    % Load PLM-Range data from aircraft which have been used to validate
    % the Initiator
    load('ValidatedAC.mat');
    
    minRef = [min(ReferenceAircraft.Range) min(ReferenceAircraft.Payload)];
    maxRef = [max(ReferenceAircraft.Range) max(ReferenceAircraft.Payload)];
    
    slopes = atan2(ReferenceAircraft.Payload, ReferenceAircraft.Range);
    
    [~,idx] = max(slopes);
    maxSlopeRef = [ReferenceAircraft.Range(idx), ReferenceAircraft.Payload(idx)];
    
    [~,idx] = min(slopes);
    minSlopeRef = [ReferenceAircraft.Range(idx), ReferenceAircraft.Payload(idx)];
    
    % Define design space using cornerpoints
    cornerLower = [interp1([0 minSlopeRef(2)],[0 minSlopeRef(1)],minRef(2)) minRef(2)];
    cornerLeft  = [minRef(1) interp1([0 maxSlopeRef(1)],[0 maxSlopeRef(2)],minRef(1))];
    cornerRight = [maxRef(1) interp1([0 minSlopeRef(1)],[0 minSlopeRef(2)],maxRef(1),'linear', 'extrap')];
    cornerUpper = [interp1([0 maxSlopeRef(2)],[0 maxSlopeRef(1)],maxRef(2),'linear','extrap') maxRef(2)];
    
    for i=1:sampleCount
        H1 = cornerLeft + (cornerUpper - cornerLeft)*samples(i,RangeField);
        H2 = cornerLower + (cornerRight - cornerLower)*samples(i,RangeField);
        vals = H1 + (H2-H1)*samples(i,PLMField);
        SampleSites{i}.Range = vals(1);
        SampleSites{i}.PayloadMass = vals(2); 
    end
    
end

% Run function to assign values which are not variables/fixed values
[SampleSites, variables, fixedVals] = setOtherVals(SampleSites, variables, fixedVals);

end

function [SampleSites, Variables, FixedVals] = setOtherVals(SampleSites, Variables, FixedVals)
% Function to assign values to parameters/requirements which are not
% variables or fixed values, but need to vary depending on the other other
% requirements.
% 
% Parameters/Requirements covered in this function:
%      - Landing Distance
%      - Take-off Distance
%      - Number of Passengers
%      - Number of Engines

% Copy and run input file for the initiator, in order to read the
% database of the Initiator.

global verbose
verbose = false;                    %#ok<NASGU>
fileName     = 'conventional.xml';
fileNameTemp = 'tempInputFile.xml';
originalFile = ['CleanInputFiles\', fileName];
copyfile(originalFile, fileNameTemp);
C = InitiatorController(fileNameTemp);
C.runModule('Database');
db = C.getModuleHandle('Database');

% In case TakeOffDistance is not specified as one of the variables or fixed
% values, but PayloadMass is, as simple linear relation between
% TakeOffDistance and PayloadMass is assumed.
if ~isfield(Variables, 'TakeOffDistance') && ~isfield(FixedVals, 'TakeOffDistance') ...
        && (isfield(Variables, 'PayloadMass') || isfield(FixedVals, 'PayloadMass'))
    dbTODist = db.getReferenceAircraft('TakeOffDistance');
    dbPLM    = db.getReferenceAircraft('PayloadMass');
    validPts = find(dbTODist);          % Remove points with zero values
    dbTODist = dbTODist(validPts);
    dbPLM    = dbPLM(validPts);
    pol = polyfit(dbPLM, dbTODist, 1);
    if isfield(Variables, 'PayloadMass')
        for i=1:length(SampleSites)
            PLM = SampleSites{i}.PayloadMass;
            SampleSites{i}.TakeOffDistance = pol(1) * PLM + pol(2);
            Variables.TakeOffDistance.type = 'Requirement';
        end
    else
        PLM = FixedVals.PayloadMass.value;
        FixedVals.TakeOffDistance.value = pol(1) * PLM + pol(2);
        FixedVals.TakeOffDistance.type  = 'Requirement';
    end
end

% In case LandingDistance is not specified as one of the variables or fixed
% values, but PayloadMass is, a simple linear relation between 
% LandingDistance and PayloadMass is assumed.
if ~isfield(Variables, 'LandingDistance') && ~isfield(FixedVals, 'LandingDistance') ...
        && (isfield(Variables, 'PayloadMass') || isfield(FixedVals, 'PayloadMass'))    
    dbLDist  = db.getReferenceAircraft('LandingDistance');
    dbPLM    = db.getReferenceAircraft('PayloadMass');
    validPts = find(dbLDist);           % Remove points with zero values
    dbLDist  = dbLDist(validPts);
    dbPLM    = dbPLM(validPts);
    pol = polyfit(dbPLM, dbLDist,1);
    if isfield(Variables, 'PayloadMass')
        for i=1:length(SampleSites)
            PLM = SampleSites{i}.PayloadMass;
            SampleSites{i}.LandingDistance = pol(1) * PLM + pol(2);
            Variables.LandingDistance.type = 'Requirement';
        end
    else
        PLM = FixedVals.PayloadMass;
        FixedVals.LandingDistance.value = pol(1) * PLM + pol(2);
        FixedVals.LandingDistance.type = 'Requirement';
    end
end

% In case PayloadMass is varied and number of passengers is not varied or
% specified, determine a matching number of passengers.
if isfield(Variables, 'PayloadMass') && (~isfield(Variables, 'Pax') || ~isfield(FixedVals, 'Pax'))
    paxMass = C.getSetting('PaxMass');           % Setting for mass of average passenger
    luggageMass = C.getSetting('LuggageMass');   % Setting forluggage mass of average passenger
    for i=1:length(SampleSites)
        PLM = SampleSites{i}.PayloadMass;
        if isfield(Variables, 'Range')
            Range = SampleSites{i}.Range;
        elseif isfield(FixedVals, 'Range')
            Range = FixedVals.Range;
        else
            Range = C.Aircraft.Requirements.Range;
        end
        
        if Range > 5000                                             % Long Range -> 60% PLM = Pax + Luggage
            pax = floor(0.6 * PLM / (luggageMass + paxMass));
        else                                                        % Short/Medium Range -> 80% PLM = Pax + Luggage    
            pax = floor(0.75 * PLM / (luggageMass + paxMass));
        end
        SampleSites{i}.Pax = pax;
        Variables.Pax.type = 'Requirement';
    end
end

% Vary number of engines in case PayloadMass is varying or given as a fixed
% value
if isfield(Variables, 'PayloadMass')
    Variables.EngineCount.type = 'other';
    for i=1:length(SampleSites)
        if SampleSites{i}.PayloadMass > 50e3
            SampleSites{i}.EngineCount = 4;
        else
            SampleSites{i}.EngineCount = 2;
        end
    end
elseif isfield(FixedVals, 'PayloadMass')
    if FixedVals.PayloadMass > 50e3
        FixedVals.EngineCount = 4;
    else
        FixedVals.EngineCount = 2;
    end
end

% Delete the temporary .xml file
delete(fileNameTemp);
verbose = true;

end