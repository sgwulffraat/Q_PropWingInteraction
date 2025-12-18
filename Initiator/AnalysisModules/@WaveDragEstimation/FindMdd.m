function [M_div,CDw_div]=FindMdd(M,CDw,obj)
% [M_div]=FindMdd(M,CDw,dCDwdM_ref,DeltaCDw_ref)
% M = Mach number
% CDw = Wave drag coefficient
% dCDwdM_ref = Reference for the slope definition, typically 0.1 (default
% method)
% DeltaCDw_ref = Reference for the Delta CDw definition, typically 0.001
method='pchip';
extrap='extrap';

DragRiseBoundaryMethod=obj.Controller.getSetting('DragRiseBoundaryMethod');
M=M(~isnan(CDw));
CDw=CDw(~isnan(CDw));
if ~isempty(M)
    CDw=CDw-min(CDw);
    dCDwdM=gradient(CDw,M);
    d2CDwdM2=gradient(dCDwdM,M);
    switch DragRiseBoundaryMethod
        case 'dCDdM'
            % if slope condition is given caculate slope method otherwise NaN
            dCDwdM_ref=obj.Controller.getSetting('DragRiseBoundaryValue');
            [M_div,i_Mdiv]=min(M(and(dCDwdM>=dCDwdM_ref,d2CDwdM2>0)));
            if i_Mdiv>1
                M_div=interp1(dCDwdM(i_Mdiv-1,i_Mdiv),M(i_Mdiv-1,i_Mdiv),dCDwdM_ref,method,extrap);
            end
            if isempty(M_div)
                [dCDwdM_uni,id] = unique(dCDwdM);
                M_div=interp1(dCDwdM_uni,M(id),dCDwdM_ref,method,extrap);
                obj.showMessage('Extrapolated drag divergence Mach number');
                %M_div=NaN;
            end
            CDw_div=interp1(M,CDw,M_div,method,extrap);
        case 'DeltaCDw'
            % if only delta condition is given calculate delta method otherwise NaN
            DeltaCDw_ref=obj.Controller.getSetting('DragRiseBoundaryValue');
            [~,i_Mdiv]=min(abs(CDw-DeltaCDw_ref));
            if M(1)<M(i_Mdiv) && M(i_Mdiv)<M(end)
                M_div=M(i_Mdiv);
            else
                M_div=NaN;
            end
            CDw_div=interp1(M,CDw,M_div,method,extrap);
        otherwise
            M_div=NaN;
            CDw_div=NaN;
            obj.showMessage('Unknown drag rise boundary. Check settings!');
    end
else
    M_div=NaN;
    CDw_div=NaN;
    
end
if isnan(M_div)
    obj.showMessage('The drag divergence Mach number cannot be estimated');
end
end