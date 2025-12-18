function [total] = sumStruct(partStruct,ignoreList)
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
            subTotal = Class2WeightEstimation.sumStruct(subStruct,ignoreList);
            totalFields = fieldnames(subTotal);
            % calculate totals
            for j = 1:length(totalFields)
                % sum CGs by multiplying by mass
                if strcmp(totalFields{j},'CG')
                    if ismember('Mass',totalFields)
                        if ~isfield(total,'CGM')
                            total.CGM = zeros(size(subTotal.CG));
                        end
                        try 
                            total.CGM = total.CGM + subTotal.CG * subTotal.Mass;
                        catch
                            keyboard
                        end
                    elseif ismember('MaxMass',totalFields)
                        if ~isfield(total,'CGM')
                            total.CGM = zeros(size(subTotal.CG));
                        end
                        total.CGM = total.CGM + subTotal.CG * subTotal.MaxMass;
                    end
                else
                    % initialise field
                    if ~isfield(total,totalFields{j})
                        total.(totalFields{j}) = ...
                            zeros(size(subTotal.(totalFields{j})));
                    end
                    total.(totalFields{j}) = total.(totalFields{j}) + ...
                        subTotal.(totalFields{j});
                end
            end
        % if it's a numeric value, add to totals
        elseif isnumeric(partStruct.(fields{i}))
            % sum CGs by multiplying by mass
            if strcmp(fields{i},'CG')
                if ismember('Mass',fields)
                    if ~isfield(total,'CGM')
                        total.CGM = zeros(size(partStruct.CG));
                    end
                    total.CGM = total.CGM + partStruct.CG * partStruct.Mass;
                elseif ismember('MaxMass',fields)
                    if ~isfield(total,'CGM')
                        total.CGM = zeros(size(partStruct.CG));
                    end
                    total.CGM = total.CGM + partStruct.CG * partStruct.MaxMass;
                end
            else
                if ~isfield(total,fields{i})
                    total.(fields{i}) = zeros(size(partStruct.(fields{i})));
                end
                total.(fields{i}) = total.(fields{i}) + partStruct.(fields{i});
            end
        end
    end
end

% Calculate CG by dividing CGM with the mass
if isfield(total,'CGM')
    M = 1;
    if isfield(total,'Mass') && total.Mass ~= 0
        M = total.Mass;
    elseif isfield(total,'MaxMass')
        M = total.MaxMass;
    end
    total.CG = total.CGM / M;
    total = rmfield(total,'CGM');
end

% Add MaxMass == Mass if not available
if ~isfield(total,'MaxMass') && isfield(total,'Mass')
    total.MaxMass = total.Mass;
end

end