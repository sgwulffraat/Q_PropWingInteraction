function moduleRunner(obj,ModuleHandle)
%MODULERUNNER Wrapper around run method to log errors

global debug

try
    ModuleHandle.run;
catch Exception
    % return to root directory
    if ~strcmpi(pwd, fileparts(which('Initiator')))
        cd(fileparts(which('Initiator')));
    end
    
%     % dump the obj and XML file in current state for reloading and debugging
%     delete(strcat(obj.Aircraft.Name,'ErrorDump.xml'))
%     copyfile(obj.XMLFile,strcat(obj.Aircraft.Name,'ErrorDump.xml'))
%     obj.XMLFile = strcat(obj.Aircraft.Name,'ErrorDump.xml');
%     save(strcat(obj.Aircraft.Name,'ErrorDump'),'obj')
    
    % Log error to XML
    h = tixiOpenDocument(obj.XMLFile);
    message = ['Error while running module ' class(ModuleHandle) ...
        ': ' Exception.message];
    tixiAddTextElement(h,'//initiator','error',message);
    tixiSaveDocument(h,obj.XMLFile);
    tixiCloseDocument(h);
    
    if debug
        errordlg([message,' in file ',Exception.stack(1).name,' line ',num2str(Exception.stack(1).line),'. Entering debug mode!'])
        dbstop(strcat(class(ModuleHandle),'/run.m'))
        ModuleHandle.run;
    else
        rethrow(Exception)
    end
    
end


end