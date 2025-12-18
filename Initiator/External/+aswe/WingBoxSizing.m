function [structure, params] = WingBoxSizing(sizingData, varargin)

options.MaxIter = 150;
options.Steps = 1;
options.MaxStepIter = inf;

options.MaxDeviations = 0.03;
options.MaxAbsChange = 1e-3;
options.Damping = 0;
options.TrimmingFactorTreshold = 2;

options.SmearingOnGrow = true;
options.SmearingOnTrim = true;
options.SmearingSigma = 1;

options.PlotIter = false;
options.Verbose = true;

options.InitialParams = struct.empty;

options = I3.ProcessArguments(options,varargin{:});

if options.PlotIter
    h = figure();
    ax = axes(h);
    xlabel(ax, 'Iteration [-]');
    ylabel(ax,'Mass [kg]');
    
    xData = nan(1,options.MaxIter * 2*options.Steps);
    yData = nan(1,options.MaxIter * 2*options.Steps);
end

if isempty(options.InitialParams)
    params = sizingData.InitialParams;
else
    params = options.InitialParams;
end
isIncreasing = true;

nParams = sum(cellfun(@(c) sum(c(:)),...
    arrayfun(@(p) structfun(@(el) numel(el), p),...
    params, 'UniformOutput', false)));
maxDeviations = nParams * options.MaxDeviations;

if ~options.Verbose
    fprintf('ASWE:');
end

iStep = 0;
iter = 0;
while iStep < options.Steps
    
    iStep = iStep + 1;
    if isIncreasing
        bestMinFactor = 1;
        currentMinFactor = inf;
        if options.Verbose
            fprintf('ASWE: Step %i: sizing structure\n',iStep);
        else
            fprintf(' Sizing..');
        end
    else
        if options.Verbose
            fprintf('ASWE: Step %i: trimming structure\n',iStep);
        else
            fprintf(' Trimming..');
        end
    end
    
    nDeviations = inf;
    maxStepIter = 0;
    while nDeviations > maxDeviations && currentMinFactor >= bestMinFactor ...
            && iter <= options.MaxIter && maxStepIter <= options.MaxStepIter
        
        structure = aswe.CreateStructure(params, sizingData);
        factors = getReserveFactors(params, structure, sizingData);
        elementNames = fieldnames(factors);
        
        nDeviations = 0;
        if isIncreasing
            bestMinFactor = inf;
        end
        
        for sIdx = 1:numel(factors)
            for eIdx = 1:numel(elementNames)
                el = elementNames{eIdx};
                if contains(lower(el),'boom')
                    minVal = sizingData.allOptions.MinBoomArea;
                elseif contains(lower(el),'skin')
                    minVal = sizingData.allOptions.MinSkinThickness;
                elseif contains(lower(el),'spar')
                    minVal = sizingData.allOptions.MinSparThickness;
                else
                    minVal = 0;
                end
                p = params(sIdx).(el);
                
                f = factors(sIdx).(el);
                
                if isIncreasing
                    idx = f < 1;
                    bestMinFactor = min([bestMinFactor; f(:)]);
                else
                    currentMinFactor = min([currentMinFactor; f(:)]);
                    idx = f > 1 * options.TrimmingFactorTreshold;
                end
                nDeviations = nDeviations + sum(idx(:));
                f(~idx) = 1;
                
                newP = p ./ f;
                diffP = newP - p;
                
                if (options.SmearingOnGrow && isIncreasing) || ...
                        (options.SmearingOnTrim && ~isIncreasing)
                    maxAbsDiff = max(abs(diffP(:)));
                    if maxAbsDiff > 0
                        for idx = 1:size(diffP,2)
                            diffP(:,idx) = imgaussfilt(diffP(:,idx),...
                                options.SmearingSigma);
                        end
                        diffP = diffP .* (maxAbsDiff / max(abs(diffP(:))));
                    end
                end
                
                idx = abs(diffP) > options.MaxAbsChange;
                diffP(idx) = sign(diffP(idx)) * options.MaxAbsChange;
                
                if ~isIncreasing
                    diffP = diffP * (1-options.Damping);
                end
                
                newP = p + diffP;
                newP(newP<minVal) = minVal;
                params(sIdx).(el) = newP;
            end
        end
        
        mass = structure.Mass;
        iter = iter + 1;
        maxStepIter = maxStepIter + 1;
        
        if options.Verbose
            fprintf('ASWE: Iteration %i mass: %g deviations: %i\n', ...
                iter, mass, nDeviations);
        else
            if mod(iter,15) == 0
                fprintf('\nASWE: ');
            end
            fprintf('%i..', iter);
        end
        
        if options.PlotIter
            xData(iter) = iter;
            yData(iter) = mass;
            
            if iter == 1
                plotHandle = plot(ax,xData,yData);
            else
                plotHandle.XData = xData;
                plotHandle.YData = yData;
            end
            drawnow;
        end
    end
    isIncreasing = ~isIncreasing;
end

structure = aswe.CreateStructure(params, sizingData);

end

function factors = getReserveFactors(params, structure, sizingData)

allowableTension = sizingData.material.tensileYieldStrength/sizingData.safetyFactor;
allowableCompression = -sizingData.material.compressiveYieldStrength/sizingData.safetyFactor;

results = structure.Stresses;
trunkIdxs = cumsum(arrayfun(@(surf) length(surf.Trunks), structure.Surfaces));
elements = fieldnames(params);
loadCases = fieldnames(results);
nCases = length(loadCases);

factors = preallocateParamStruct(params);

sIdx = 0;
for cIdx = 1:nCases
    mIdx = 1;
    caseResults = results.(loadCases{cIdx});
    for tIdx = 1:length(caseResults.trunk)
        trunkResults = caseResults.trunk(tIdx);
        newSIdx = find(trunkIdxs>=tIdx,1);
        if newSIdx ~= sIdx
            mIdx = 1;
        end
        sIdx = newSIdx;
        for eIdx = 1:length(elements)
            stresses = trunkResults.(elements{eIdx});
            existingFactors = factors(sIdx).(elements{eIdx})(mIdx:mIdx+size(stresses,1)-1,:);
            
            f = nan(size(stresses));
            f(stresses>=0) = allowableTension ./ stresses(stresses>=0);
            f(stresses<0) = allowableCompression ./ stresses(stresses<0);
            
            factors(sIdx).(elements{eIdx})(mIdx:mIdx+size(f,1)-1,:) = min(existingFactors, f);
        end
        mIdx = mIdx + size(f,1);
    end
end

end

function s = preallocateParamStruct(params)
elements = fieldnames(params);
s = struct;
for sIdx = 1:numel(params)
    for eIdx = 1:numel(elements)
        s(sIdx).(elements{eIdx}) = nan(size(params(sIdx).(elements{eIdx})));
    end
end
end