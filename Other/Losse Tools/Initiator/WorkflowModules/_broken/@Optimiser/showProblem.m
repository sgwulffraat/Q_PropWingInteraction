%%% Shows problem description in command window
function showProblem(obj)

initProblem(obj);

obj.showMessage(sprintf('Objectives (%u):',length(obj.Problem.ObjFcn)));
obj.showMessage(sprintf(' #   Label                   Scaling   Function'));
for i=1:length(obj.Problem.ObjFcn)
    label = obj.Problem.Labels.Objectives{i};
    
    if length(label) > 20
        label = strcat(label(1:18),'..');
    end
    
    objFcn = obj.Problem.ObjFcn{i};
    if isa(obj.Problem.ObjFcn{i},'function_handle')
        objFcn = func2str(obj.Problem.ObjFcn{i});
    end
    
    obj.showMessage(sprintf('%2u   %-22.20s %7.2g    %s',i,label,obj.Problem.ObjScaling{i},objFcn));
end

obj.showMessage(sprintf('Design variables (%u):',length(obj.Problem.AssignFcn)));

obj.showMessage(sprintf(' #   Label                   Bounds     Start   Active  Scaling   Function'));

for i=1:length(obj.Problem.AssignFcn)
    
    if isempty(obj.Problem.Selected) || obj.Problem.Selected(i) ~= 0
        status = 'Y';
    else
        status = 'N';
    end
    
    label = obj.Problem.Labels.DesignVars{i};
    
    if length(label) > 17
        label = strcat(label(1:15),'..');
    end

    assFcn = obj.Problem.AssignFcn{i};
    if isa(obj.Problem.AssignFcn{i},'function_handle')
        assFcn = func2str(obj.Problem.AssignFcn{i});
    end
    
    obj.showMessage(sprintf('%2u   %-18.17s %7.2g;%-7.2g %-7.2g  %-5.1s  %s      %s', ...
        i,label,...
        obj.Problem.LowerBound(i),obj.Problem.UpperBound(i),obj.Problem.Start(i),...
        status,num2str(obj.Problem.DesignVarScaling{i}),assFcn));
end

obj.showMessage(sprintf('Constraints (%u):',length(obj.Problem.ConFcn)));

if ~isempty(obj.Problem.ConFcn)
    obj.showMessage(sprintf(' #   Label                   Function'));
end

for i=1:length(obj.Problem.ConFcn)
    label = obj.Problem.Labels.Constraints{i};
    
    if length(label) > 20
        label = strcat(label(1:18),'..');
    end
    
    conFcn = obj.Problem.ConFcn{i};
    if isa(obj.Problem.ConFcn{i},'function_handle')
        conFcn = func2str(obj.Problem.ConFcn{i});
    end
    
    obj.showMessage(sprintf('%2u   %-22.20s %s',i,label,conFcn));
end

obj.showMessage(sprintf('Module list (%u): %s',length(obj.Problem.ModuleList), strjoin(obj.Problem.ModuleList,',')));

obj.showMessage(sprintf('Optimisation algorithm: %s',obj.Problem.Algorithm));

end