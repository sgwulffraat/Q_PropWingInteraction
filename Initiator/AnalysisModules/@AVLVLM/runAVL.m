function results = runAVL(varargin)

runType = varargin{2};

if strcmpi(runType,'cl')
    obj = varargin{1};
    Input = varargin{3};
    AVLDir = varargin{4};
    inputFile= varargin{5};
    CL = varargin{6};
    controlList = varargin{7};
    deflections = varargin{8};
    avltrim = varargin{9};
elseif strcmpi(runType,'alpha') %%Add Horizontaltail Option 
    obj = varargin{1};
    Input = varargin{3};
    AVLDir = varargin{4};
    inputFile = varargin{5};
    alpha = varargin{6};
    controlList = varargin{7};
    deflections = varargin{8};
    avltrim = varargin{9};
elseif strcmpi(runType,'CA')
    obj = varargin{1};
    Input = varargin{3};
    AVLDir = varargin{4};
    inputFile = varargin{5};
    alpha = varargin{6};
    controlList = varargin{7};
    deflections = varargin{8};
    avltrim = false;
else
    error('Unkown run type!');
end

ATM = Atmosphere(obj.Aircraft.Requirements.Altitude);
Airspeed = obj.Aircraft.Requirements.CruiseMach * ATM.SpeedOfSound;
Sref = Input.Reference(1);
MAC = Input.Reference(2);
CG = Input.GeoRef;

if nargin < 8
    deflections = [];
end

%% Create key file
delete([AVLDir obj.Data.FileId '*.key']);

fid = fopen(strcat(AVLDir,obj.Data.FileId,'_run.key'),'w');
fprintf(fid,'%s\n',['load ' inputFile]);
fprintf(fid,'%s\n','oper');

if strcmpi(runType,'cl')
    N = length(CL);
else
    N = 1;
end

for n = 1:N
    if n > 1
        fprintf(fid,'%s\n','+');
    end
    fprintf(fid,'%s\n%s\n','n',['run-' num2str(n)]);
    
    if strcmpi(runType,'cl')
        fprintf(fid,'%s\n','a');
        fprintf(fid,'%s\n%g\n','c',CL(n));
        fprintf(fid,'m\n');
        fprintf(fid,'mn %g\n',Input.Mach);
        fprintf(fid,'\n');
        if ((obj.Controller.getSetting('TrimAVL') == 1 && strcmp(obj.Aircraft.Type,'Prandtl') == 1) || strcmp(obj.Aircraft.Type,'Prandtl') == 0) %necessary because prandtl planes have extra trim setting
            for i = 1:length(controlList)
                if avltrim && strcmpi(controlList{i},'elevator')
                    if strcmp(obj.Aircraft.Type,'BlendedWingBody')
                        if isfield(obj.ModuleInput,'TrimmedException') && obj.ModuleInput.TrimmedException
                            fprintf(fid,'%s\n%s\n%g\n',strcat('d',num2str(i)),'pm',0);
                        else
                            fprintf(fid,'%s\n%s\n%g\n',strcat('d',num2str(i)),'d1',0);   %%%%%%%%%%%%% Removing trim for BWB as it gives too high CDi at the moment
                        end
                    else
                        fprintf(fid,'%s\n%s\n%g\n',strcat('d',num2str(i)),'pm',0);
                    end
                elseif avltrim && strcmpi(controlList{i},'aileron')
                    fprintf(fid,'%s\n%s\n%g\n',strcat('d',num2str(i)),'rm',0);
                elseif avltrim && strcmpi(controlList{i},'rudder')
                    fprintf(fid,'%s\n%s\n%g\n',strcat('d',num2str(i)),'ym',0);
                else
                    fprintf(fid,'%s\n%s\n%s\n',(strcat('d',num2str(i))),(strcat('d',num2str(i))),num2str(deflections(i))); % set each CS to the calculated deflection
                end
            end
        end
        
        fprintf(fid,'%s\n','x');
        fprintf(fid,'%s\n','fs');
        fprintf(fid,'%s\n',strcat([obj.Data.FileId '_stripforces-' num2str(n) '.dat']));
        fprintf(fid,'%s\n','st');
        fprintf(fid,'%s\n',strcat([obj.Data.FileId '_coefficients-' num2str(n) '.dat']));
    elseif strcmp(runType,'alpha')
        fprintf(fid,'%s\n%s\n%s\n','a','a',num2str(alpha));
        fprintf(fid,'m\n');
        fprintf(fid,'mn %g\n',Input.Mach);
        fprintf(fid,'\n');
        for i = 1:length(controlList)
            if avltrim && strcmpi(controlList{i},'elevator')
                if strcmp(obj.Aircraft.Type,'BlendedWingBody')
                    fprintf(fid,'%s\n%s\n%g\n',strcat('d',num2str(i)),'d1',0);  %%%%%%%%%%%%% Removing trim for BWB as it gives too high CDi at the moment
                else
                    fprintf(fid,'%s\n%s\n%g\n',strcat('d',num2str(i)),'pm',0);
                end                
            elseif avltrim && strcmpi(controlList{i})
                fprintf(fid,'%s\n%s\n%g\n',strcat('d',num2str(i)),'rm',0);
            elseif avltrim && strcmpi(controlList{i},'rudder')
                fprintf(fid,'%s\n%s\n%g\n',strcat('d',num2str(i)),'ym',0);
            else
                fprintf(fid,'%s\n%s\n%s\n',(strcat('d',num2str(i))),(strcat('d',num2str(i))),num2str(deflections(i))); % set each CS to the calculated deflection
            end
        end
        fprintf(fid,'%s\n','x');
        fprintf(fid,'%s\n','fs');
        fprintf(fid,'%s\n',strcat([obj.Data.FileId '_stripforces-' num2str(n) '.dat']));
        fprintf(fid,'%s\n','st');
        fprintf(fid,'%s\n',strcat([obj.Data.FileId '_coefficients-' num2str(n) '.dat']));
    elseif strcmp(runType,'CA')
        fprintf(fid,'%s\n%s\n%s\n','a','a',alpha);
        for i = 1:length(controlList)
            fprintf(fid,'%s\n%s\n%s\n',(strcat('d',num2str(i))),(strcat('d',num2str(i))),num2str(deflections(i))); % set each CS to the calculated deflection 
        end
    fprintf(fid,'%s\n','x');
    fprintf(fid,'%s\n','fs');
    fprintf(fid,'%s\n',strcat([obj.Data.FileId '_stripforces-' num2str(n) '.dat']));
    fprintf(fid,'%s\n','st');
    fprintf(fid,'%s\n',strcat([obj.Data.FileId '_coefficients-' num2str(n) '.dat']));
    end
end
fprintf(fid,'\nquit\n');    
fclose(fid);

%% run AVL

cd(AVLDir);
if ispc
    [~,~] = jsystem(sprintf('avl<%s_run.key>NUL',obj.Data.FileId));
elseif ismac
    setenv('GFORTRAN_STDIN_UNIT', '5')
    setenv('GFORTRAN_STDOUT_UNIT', '6')
    setenv('GFORTRAN_STDERR_UNIT', '0')
    setenv('DYLD_LIBRARY_PATH', '/usr/local/bin')
    [~,~] = jsystem(sprintf('./avl_maci64<%s_run.key>/dev/null',obj.Data.FileId));
    setenv('GFORTRAN_STDIN_UNIT', '-1')
    setenv('GFORTRAN_STDOUT_UNIT', '-1')
    setenv('GFORTRAN_STDERR_UNIT', '-1')
elseif isunix
    % workaround for bug,
    % source: www.mathworks.co.uk/matlabcentral/answers/44388#answer_56185
    setenv('GFORTRAN_STDIN_UNIT', '5')
    setenv('GFORTRAN_STDOUT_UNIT', '6')
    setenv('GFORTRAN_STDERR_UNIT', '0')
    [~,~] = jsystem(sprintf('./avl_glnxa64<%s_run.key>/dev/null',obj.Data.FileId));
    setenv('GFORTRAN_STDIN_UNIT', '-1')
    setenv('GFORTRAN_STDOUT_UNIT', '-1')
    setenv('GFORTRAN_STDERR_UNIT', '-1')
else
    error('AVL not available on this machine');
end
cd(strcat('..',filesep,'..'));
% pause(2)
%% parse output
for n = 1:N
    if strcmpi(runType, 'cl') || strcmp(runType, 'CA') || strcmp(runType, 'alpha')
        fileName = [obj.Data.FileId '_coefficients-' num2str(n) '.dat'];
%         if exist(fileName,'file') == 0
%             pause(0.5)
%         end
        fileString = fileread(strcat(AVLDir,fileName));
        delete([AVLDir fileName]);
    
        [sIdx,eIdx] = regexp(fileString,['(?<=(Run case: run-' num2str(n) ')).*(?=(---------------------------------------------------------------))']);
        caseString = fileString(sIdx:eIdx);
    
        results(n).Alpha = findVarInText(caseString,'Alpha');
        results(n).Beta = findVarInText(caseString,'Beta');
    
        results(n).CL = findVarInText(caseString,'CLtot');
        results(n).Cm = findVarInText(caseString,'Cmtot');
        results(n).CD = findVarInText(caseString,'CDtot');
        results(n).Oswald = findVarInText(caseString,'e');
        results(n).Xnp = findVarInText(fileString,'Xnp');
    
        if avltrim
            results(n).Trim.Aileron = findVarInText(caseString,'aileron');
            results(n).Trim.elevator = findVarInText(caseString,'elevator');
            results(n).Trim.Rudder = findVarInText(caseString,'rudder');
        else %eif strcmpi(runType,'CA') % if aircraft is trimmed by CA methods, then store multiple elevators separately
            for i = 1:length(controlList)
                results(n).(strcat('elevator',num2str(i))) = findVarInText(caseString,(strcat('elevator',num2str(i))));
            end
        end
    
        [sIdx,eIdx] = regexp(fileString,'(?<=(Stability-axis derivatives...)).*');
    
        derivString = fileString(sIdx:eIdx);
    
        results(n).Derivatives.CLa = findVarInText(derivString,'CLa');
        results(n).Derivatives.CYa = findVarInText(derivString,'CYa');
        results(n).Derivatives.Cla = findVarInText(derivString,'Cla');
        results(n).Derivatives.Cma = findVarInText(derivString,'Cma');
        results(n).Derivatives.Cna = findVarInText(derivString,'Cna');
    
        results(n).Derivatives.CLb = findVarInText(derivString,'CLb');
        results(n).Derivatives.CYb = findVarInText(derivString,'CYb');
        results(n).Derivatives.Clb = findVarInText(derivString,'Clb');
        results(n).Derivatives.Cmb = findVarInText(derivString,'Cmb');
        results(n).Derivatives.Cnb = findVarInText(derivString,'Cnb');
    
        results(n).Derivatives.CLp = findVarInText(derivString,'CLp');
        results(n).Derivatives.CYp = findVarInText(derivString,'CYp');
        results(n).Derivatives.Clp = findVarInText(derivString,'Clp');
        results(n).Derivatives.Cmp = findVarInText(derivString,'Cmp');
        results(n).Derivatives.Cnp = findVarInText(derivString,'Cnp');
    
        results(n).Derivatives.CLq = findVarInText(derivString,'CLq');
        results(n).Derivatives.CYq = findVarInText(derivString,'CYq');
        results(n).Derivatives.Clq = findVarInText(derivString,'Clq');
        results(n).Derivatives.Cmq = findVarInText(derivString,'Cmq');
        results(n).Derivatives.Cnq = findVarInText(derivString,'Cnq');
    
        results(n).Derivatives.CLr = findVarInText(derivString,'CLr');
        results(n).Derivatives.CYr = findVarInText(derivString,'CYr');
        results(n).Derivatives.Clr = findVarInText(derivString,'Clr');
        results(n).Derivatives.Cmr = findVarInText(derivString,'Cmr');
        results(n).Derivatives.Cnr = findVarInText(derivString,'Cnr');
    
        for i = 1:length(controlList)
            results(n).Derivatives.(strcat('CL',controlList{i})) = findVarInText(derivString,strcat('CLd',num2str(i))); % d1 is derivatives of controlList{1}, so it's correct like this
            results(n).Derivatives.(strcat('CY',controlList{i})) = findVarInText(derivString,strcat('CYd',num2str(i)));
            results(n).Derivatives.(strcat('Cl',controlList{i})) = findVarInText(derivString,strcat('Cld',num2str(i)));
            results(n).Derivatives.(strcat('Cm',controlList{i})) = findVarInText(derivString,strcat('Cmd',num2str(i)));
            results(n).Derivatives.(strcat('Cn',controlList{i})) = findVarInText(derivString,strcat('Cnd',num2str(i)));
            results(n).Derivatives.(strcat('CD',controlList{i})) = findVarInText(derivString,strcat('CDffd',num2str(i)));
            results(n).Derivatives.(strcat('e',controlList{i})) = findVarInText(derivString,strcat('ed',num2str(i)));
        end
    
        fileName = [obj.Data.FileId '_stripforces-' num2str(n) '.dat'];
        fileString = fileread(strcat(AVLDir,fileName));
        delete([AVLDir fileName]);
    
        idx = 1;
        while true
            [sIdx,eIdx] = regexp(fileString,['(?<=(Surface # ' num2str(idx) ')\s*).*(?=(\s*Surface # ' num2str(idx+1) '))']);
            if isempty(sIdx)
                [sIdx,eIdx] = regexp(fileString,['(?<=(Surface # ' num2str(idx) ')\s*).*(?=(---------------------------------------------------------------))']);
                if isempty(sIdx)
                    break
                end
            end
            surfaceString = fileString(sIdx:eIdx);
        
            [sIdx,eIdx] = regexp(surfaceString,'[\w\s()-]*(?=\s*\n)','once');
            surfaceName = removeSpaces(surfaceString(sIdx:eIdx));
        
            results(n).Surfaces.(surfaceName).CL = findVarInText(surfaceString,'CLsurf');
            results(n).Surfaces.(surfaceName).CD = findVarInText(surfaceString,'CDsurf');
            results(n).Surfaces.(surfaceName).CM = findVarInText(surfaceString,'Cmsurf');
            results(n).Surfaces.(surfaceName).L = 1/2 * ATM.Density * Airspeed^2 * results(n).Surfaces.(surfaceName).CL * Sref;
            results(n).Surfaces.(surfaceName).M = 1/2 * ATM.Density * Airspeed^2 * results(n).Surfaces.(surfaceName).CM * Sref * MAC;
        
            [sIdx,eIdx] = regexp(surfaceString,'(?<=(C.P.x/c)).*');
            dataString = surfaceString(sIdx:eIdx);
            % Get first 11 colums of surface data
            [sIdx,eIdx] = regexp(dataString,'(?<=\n)(\s+\S+\s+){11}');
            
            usedCols = [2 3 4 5 6 8 9 11];
            surfaceData = zeros(length(usedCols), length(sIdx));

            for rIdx = 1:length(sIdx)
                rowCell = strsplit(strtrim(dataString(sIdx(rIdx):eIdx(rIdx))));
                dataRow = cellfun(@(c) str2double(c), rowCell(usedCols));
                surfaceData(:, rIdx) = dataRow;
            end
        
            results(n).Surfaces.(surfaceName).Y = surfaceData(1,:);
            results(n).Surfaces.(surfaceName).Chord = surfaceData(2,:);
            results(n).Surfaces.(surfaceName).Area = surfaceData(3,:);
            %results(n).Surfaces.(surfaceName).Clc = surfaceData(4,:);
            results(n).Surfaces.(surfaceName).Clc = surfaceData(2,:).*surfaceData(6,:); % Bugfix for strange behaviour around root and tip
            results(n).Surfaces.(surfaceName).ai = surfaceData(5,:);
            results(n).Surfaces.(surfaceName).Cl = surfaceData(6,:);
            results(n).Surfaces.(surfaceName).Cd = surfaceData(7,:);
            results(n).Surfaces.(surfaceName).Cm = surfaceData(8,:);
        
            idx = idx + 1;
        end
    
        results(n).Reference.Density = ATM.Density;
        results(n).Reference.Gravity = ATM.Gravity;
        results(n).Reference.Airspeed = Airspeed;
        results(n).Reference.Area = Sref;
        results(n).Reference.Chord= MAC;
        results(n).Reference.Point= CG;
    end
end

end

function value = findVarInText(textString,varName)

[sIdx,eIdx] = regexp(textString,strcat('(?<=','(',varName,')\s*(=)\s*',')[-\d.]*'));
value = str2double(textString(sIdx:eIdx));

end
