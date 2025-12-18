function showMessage(obj,messageString)
%Prints message to CLI

if obj.Controller.getSetting('ShowMessages')
   
%     if ~isa(obj,'WorkflowModule')
%         fprintf('%s: %s \nRun: %s... \n',class(obj),messageString,class(obj));
%     else
        fprintf('%s: %s \n',class(obj),messageString);
%     end
        
end

end

