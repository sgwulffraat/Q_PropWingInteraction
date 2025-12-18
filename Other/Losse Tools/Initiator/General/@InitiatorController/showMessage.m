function showMessage(messageString)
%Prints message to CLI

if obj.Controller.getSetting('ShowMessages')    
    fprintf('Initiator: %s\n',messageString);   
end

end

