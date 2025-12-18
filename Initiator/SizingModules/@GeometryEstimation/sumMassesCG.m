function [total] = sumMassesCG(partStruct,ignoreList)
%SUMSTRUCT Sums the masses and CGs of a weightresult structure

if nargin == 1
    ignoreList = {};
end

total = struct;
fields = fieldnames(partStruct);
for i = 1:length(fields)
    % continue if field is not on the ignoreList
    if ~ismember(fields{i},ignoreList)
        % if its a struct, call sumStruct recursive
        if isstruct(partStruct.(fields{i}))
            % create sub-struct
            subStruct = partStruct.(fields{i});
            subTotal = GeometryEstimation.sumMassesCG(subStruct,ignoreList);
            totalFields = fieldnames(subTotal);
            % calculate totals
            for j = 1:length(totalFields)
                % sum CGs by multiplying by mass
                if strcmp(totalFields{j},'Mass') || strcmp(totalFields{j},'CGM')
                    % initialise field
                    if ~isfield(total,totalFields{j})
                        total.(totalFields{j}) = ...
                            zeros(size(subTotal.(totalFields{j})));
                    end
                    if size(total.(totalFields{j})) == size(subTotal.(totalFields{j}))
                        total.(totalFields{j}) = total.(totalFields{j}) + ...
                            subTotal.(totalFields{j});
                    end
                end
            end
        % if it's a numeric value, add to totals
        elseif isnumeric(partStruct.(fields{i}))
            % sum CGs by multiplying by mass
            if strcmp(fields{i},'Mass') || strcmp(fields{i},'CGM')
                if ~isfield(total,fields{i})
                    total.(fields{i}) = zeros(size(partStruct.(fields{i})));
                end
                if ~isfield(total,'CGM')
                    total.CGM = zeros(size(partStruct.CG));
                end
                total.(fields{i}) = total.(fields{i}) + partStruct.(fields{i});
%                 if total.CGM == zeros(size(partStruct.CG))
                    total.CGM = total.CGM + partStruct.CG*partStruct.Mass;
%                 end
            end
        end
    end
end
total.CG = total.CGM / total.Mass;