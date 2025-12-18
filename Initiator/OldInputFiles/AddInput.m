function AddInput(Parameters,Category,Force)
% Function to open all existing input files and insert
%  a new 'Parameter' under 'Category'. 
%  Example: 'RootAirfoil' under 'Configuration' or 'Altitude' 
%           as 'Mission'
% If a category does not exist yet, you can force its creation
%  by setting the third input 'Force' to true.
%
% The input has to be a struct with individual parameters
%  given as individual fields within the main struct. The data
%  within a field is converted automatically.
%
% Run this function within the CleanInputFiles directory after 
%  initializing the Initiator (to include the TIXI folder).

if nargin == 2
    Force = false;
end

%% Get all input files
files = ls('*.xml');
% files = ls('*test.xml');
filenames = cell(1);
j=1;
for i = 1:size(files,1)
    if isempty(strfind(files(i,:),'setting')) % dont include setting files
        filenames{j,1} = strrep(files(i,:),' ',''); % exclude spaces
        j = j+1;
    end
end
if isempty(filenames)
    fprintf('No input files found, check directory.\n')
end

%% Per input file, find the category and place new parameter
base = '/initiator/aircraft';
if strcmpi(Category,'mission')
    base = [base '/missions'];
    label = 'requirement';
    categoryPath = [base '/' Category '[1]'];
else
    label = 'parameter';
    categoryPath = [base '/' Category];
end


for i = 1:length(filenames)
    h = tixiOpenDocument(filenames{i});
    categoryCount = tixiGetNumberOfChilds(h, base);

    % Check for category name
    flag = true;
    for j = 1:categoryCount
        child = tixiGetChildNodeName(h,base,j);
        if strcmp(child,Category)
            flag = false;
            break
        end
    end

    if flag && Force
        fprintf(['Did not find Category <' Category '> (case sensitive) in file ' filenames{i} '.\n Created new category!\n\n']);
        tixiCreateElement(h,base,Category);
    elseif flag
        fprintf(['Did not find Category <' Category '> (case sensitive) in file ' filenames{i} '.\n Did not place parameter!\n\n']);
        continue
    end
        
    % Place new input
    list = fieldnames(Parameters);
    for j = 1:length(list);
        name = list{j};
        value = Parameters.(name);
        M = tixiGetNamedChildrenCount(h, categoryPath, label);
        
        flag = false;
        for k = 1:M
            currentNamePath = [categoryPath '/' label '[' num2str(k) ']/name'];
            try
            currentName = tixiGetTextElement(h, currentNamePath);
            catch
                keyboard
            end
            if strcmpi(name,currentName)
                flag = true;
                break
            end
        end
        if flag
            fprintf(['Parameter <' name '> already exists in file ' filenames{i} '! Not placing parameter.\n']);
            continue
        end

        currentParameterPath = [categoryPath '/' label '[' num2str(M+1) ']'];
        tixiCreateElement(h,categoryPath,label);
        tixiAddTextElement(h,currentParameterPath,'name',name);
        
        % Handling of cases (using TIXI routines)
        flag = writeSetting(h,currentParameterPath,value,name);
        if flag
            tixiRemoveElement(h,currentParameterPath)
            continue
        end

        fprintf(['Succesfully added in ' filenames{i} ' <' name '> at place ' num2str(M+1) '.\n'])
    end
       
    % Save & Close
    tixiSaveDocument(h,filenames{i});
    tixiUIDCheckDuplicates(h);
    tixiCloseDocument(h);
        
end

end