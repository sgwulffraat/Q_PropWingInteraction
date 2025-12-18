function results = runAVL(self, geometry, cases)

name = removeSpaces(self.Aircraft.Name);

casesList = cases(:);

% sort by Mach number to speed up computation
[~, idx] = sort(arrayfun(@(c) c.States('Mach'), casesList));
sortedCases = casesList(idx);

% if parallel toolbox is present, run parallel
if ~isempty(ver('distcomp'))
    % partition cases
    p = gcp;
    N = p.NumWorkers;
    [partitionedCases, N] = partitionCases(sortedCases, N);
    
    sessionResults = cell(1,N);
    parfor pIdx = 1:N
        pCases = partitionedCases{pIdx};
        
        % renumber cases for avl
        oldNumber = [pCases.Number];
        for idx = 1:length(pCases)
            pCases(idx).Number = idx;
        end
        
        session = avl.Session('Geometry', geometry,...
            'Cases', pCases,...
            'ModelName', name);
        
        results = session.Results;
        
        % restore numbering
        for idx = 1:length(pCases)
            results(idx).Number = oldNumber(idx);
        end
        sessionResults{pIdx} = results;
    end
    
    results = [sessionResults{:}];
    [~, idx] = sort([results.Number]);
    results = results(idx);
else
    
    % Partition to avoid 25 cases AVL limit
    [partitionedCases, N] = partitionCases(sortedCases, 1);
    
    sessionResults = cell(1,N);
    for pIdx = 1:N
        pCases = partitionedCases{pIdx};
        
        % renumber cases for avl
        oldNumber = [pCases.Number];
        for idx = 1:length(pCases)
            pCases(idx).Number = idx;
        end
        
        session = avl.Session('Geometry', geometry,...
            'Cases', pCases,...
            'ModelName', name);
        
        results = session.Results;
        
        % restore numbering
        for idx = 1:length(pCases)
            results(idx).Number = oldNumber(idx);
        end
        sessionResults{pIdx} = results;
    end
    
    results = [sessionResults{:}];
    [~, idx] = sort([results.Number]);
    results = results(idx);
end

end

function [partitionedCases, N] = partitionCases(cases, N)
n = ceil(length(cases) / N);

% AVL limit
if n > 25
    n = 25;
    N = ceil(length(cases)/n);
end

partitionedCases = cell(1, N);
for idx = 1:N
    sIdx = 1+((idx-1)*n);
    if idx == N
        partitionedCases{idx} = cases(sIdx:end);
    else
        partitionedCases{idx} = cases(sIdx:idx*n);
    end
end
end