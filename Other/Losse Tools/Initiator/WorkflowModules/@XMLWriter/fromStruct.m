function fromStruct(h,xpath,structure,overwrite)
%WRITESTRUCT writes a struct to XML

tixiUsePrettyPrint(h,true);
structClasses = {'Cargo','CargoBay','Cabin','Airfoil','ULD','Pylon','Motor','Fan'}; % treat these classes as if it were structs

if nargin == 3
    overwrite = false;
end

slashIdx = strfind(xpath,'/');
parentPath = xpath(1:slashIdx(end)-1);
name = xpath(slashIdx(end)+1:end);

if overwrite
    if tixiCheckElement(h,xpath)
        nElements = tixiGetNamedChildrenCount(h,parentPath,name);
        for n = 1:nElements
            tixiRemoveElement(h,[xpath '[' num2str(n) ']']);
        end
    end
end

tixiCreateElement(h,parentPath,name);

names = fieldnames(structure);
% sort in reverse order, to be sure data in XML is in alphabetical order
names = flipud(sort(names)); %#ok<FLPST>
for i = 1:length(names)
    if ~tixiCheckElement(h,[xpath '/' names{i}])
        if iscell(structure.(names{i})) ||...
                isstruct(structure.(names{i})) ||...
                ismember(class(structure.(names{i})),structClasses)
            count = length(structure.(names{i}));
        else
            count = 1;
        end
        for j = 1:count
            if count > 1
                if iscell(structure.(names{i}))
                    value = structure.(names{i}){j};
                else
                    value = structure.(names{i})(j);
                end
            else
                if iscell(structure.(names{i}))
                    value = structure.(names{i}){j};
                else
                    value = structure.(names{i});
                end
            end
            if ~isempty(value)
                % Recursive call if struct is found
                if isstruct(value)
                    tixiCreateElementAtIndex(h,xpath,names{i},j);
                    XMLWriter.fromStruct(h,[xpath '/' strcat(names{i},'[',num2str(j),']')],value,overwrite);
                    % Create list from cell array and writes as text
                elseif isobject(value)
                    tixiCreateElementAtIndex(h,xpath,names{i},j);
                    XMLWriter.fromStruct(h,[xpath '/' strcat(names{i},'[',num2str(j),']')],value,overwrite);
                    % Create list from cell array and writes as text
                elseif iscell(value)
                    s = '';
                    for k = 1:length(value)
                        s = strcat(s,num2str(value{k}));
                        if k ~= length(value)
                            s = strcat(s,',');
                        end
                        tixiAddTextElementAtIndex(h,xpath,names{i},s,j);
                    end
                    % Handle logical values
                elseif islogical(value)
                    if value
                        textValue = 'true';
                    else
                        textValue = 'false';
                    end
                    tixiAddTextElementAtIndex(h,xpath,names{i},textValue,j);
                elseif ischar(value)
                    tixiAddTextElementAtIndex(h,xpath,names{i},value,j);
                    % if more than 1 values are found, create vector or matrix
                elseif length(value) > 1;
                    dimensions = size(value);
                    % Create vector
                    if sum(dimensions == 1)
                        textValue = '';
                        for k = 1:length(value)
                            if k == length(value)
                                textValue = [textValue num2str(value(k))];
                            else
                                textValue = [textValue strcat(num2str(value(k)),';')];
                            end
                        end
                        tixiAddTextElementAtIndex(h,xpath,names{i},textValue,j);
                        tixiAddTextAttribute(h,[xpath '/' strcat(names{i},'[',num2str(j),']')],'mapType','vector');
                        
                        % Create matrix
                    elseif length(dimensions) == 2
                        matrixStruct = struct;
                        for k = 1:size(value,1)
                            for l = 1:size(value,2)
                                matrixStruct.r{k}.c{l} = value(k,l);
                            end
                        end
                        tixiCreateElementAtIndex(h,xpath,names{i},j);
                        XMLWriter.fromStruct(h,[xpath '/' strcat(names{i},'[',num2str(j),']')],matrixStruct,overwrite);
                    else
                        % No support for 3D or higher order matrices
                        warning([elname 'not written to XML!']);
                    end
                else
                    try
                    tixiAddTextElementAtIndex(h,xpath,names{i},num2str(value),j);
                    catch
                        keyboard
                    end
                end
            end
        end
    end
end
end

