% ------------------------------------------------------------------------
% m-file   fair
% purpose: Returns temperature dependent properties given the fuel-air-ratio 
%           and another temperature dependent property. 
% inputs:  choice
%          f  (fuel-air-ratio)
%          Tt (total temperature)
%          ht (total enthalpy)
%          Pr (relative pressure)
% outputs: Tt (total temperature)
%          ht (total enthalpy)
%          Pr (relative pressure)
%          cp (specific heat at constant pressure)
%          R  (gas constant)
%          gamma (specific heat ratio)
%          a  (speed of sound)
% author: Erwin Kok
% ------------------------------------------------------------------------
%%
function [Tt, ht, Pr, cp, R, gamma, a] = fair(choice, f, Tt, ht, Pr)
global GASDATA

switch choice
    case 1 %knowns: f, Tt
        ht = interp2(GASDATA.f, GASDATA.T, GASDATA.h, f, Tt);
        Pr = interp2(GASDATA.f, GASDATA.T, GASDATA.pr, f, Tt);
        cp = interp2(GASDATA.f, GASDATA.T, GASDATA.cp, f, Tt);
        R = interp1(GASDATA.f, GASDATA.R, f);
        gamma = cp/(cp-R);
        a = sqrt(gamma*R*Tt);
   
    
    case 2 %knowns: f, ht
        %slighty different interpolation method
        %first find h-column for f by interpolation
        ht_f = interp2(GASDATA.f, GASDATA.T, GASDATA.h, f, GASDATA.T);
        
        %now perform interpolation between T and ht_f
        Tt = interp1(ht_f, GASDATA.T, ht);
        
        %proceed as in choice 1
        Pr = interp2(GASDATA.f, GASDATA.T, GASDATA.pr, f, Tt);
        cp = interp2(GASDATA.f, GASDATA.T, GASDATA.cp, f, Tt);
        R = interp1(GASDATA.f, GASDATA.R, f);
        gamma = cp/(cp-R);
        a = sqrt(gamma*R*Tt);

        
    case 3 %knowns: f, Pr
        %same interpolation approach as choice 2
        Pr_f = interp2(GASDATA.f, GASDATA.T, GASDATA.pr, f, GASDATA.T);
        Tt = interp1(Pr_f, GASDATA.T, Pr);
        
        ht = interp2(GASDATA.f, GASDATA.T, GASDATA.h, f, Tt);
        cp = interp2(GASDATA.f, GASDATA.T, GASDATA.cp, f, Tt);
        R = interp1(GASDATA.f, GASDATA.R, f);
        gamma = cp/(cp-R);
        a = sqrt(gamma*R*Tt);

end


% older versions
%--------------------------------------------------------------------------
% switch choice
%     case 1 %knowns: f, Tt
%         ht = interp1(GASDATA(:,1),GASDATA(:,2),Tt,'spline');
%         Pr = interp1(GASDATA(:,1),GASDATA(:,3),Tt,'spline');
%         
%         % cp = dht/dTt
%         dTt = 0.1;
%         dht = interp1(GASDATA(:,1),GASDATA(:,2),Tt+dTt,'spline')-interp1(GASDATA(:,1),GASDATA(:,2),Tt,'spline');
%         cp = dht/dTt;
%         
%         R = 287.05;
%         gamma = cp/(cp-R);
%         a = sqrt(gamma*R*Tt);
%     
%     
%     case 2 %knowns: f, ht
%         Tt = interp1(GASDATA(:,2),GASDATA(:,1),ht,'spline');
%         Pr = interp1(GASDATA(:,2),GASDATA(:,3),ht,'spline');
%         
%         % cp = dht/dTt
%         dTt = 0.1;
%         dht = interp1(GASDATA(:,1),GASDATA(:,2),Tt+dTt,'spline')-interp1(GASDATA(:,1),GASDATA(:,2),Tt,'spline');
%         cp = dht/dTt;
%         
%         R = 287.05;
%         gamma = cp/(cp-R);
%         a = sqrt(gamma*R*Tt);
%     
%     
%     case 3 %knowns: f, Pr
%         Tt = interp1(GASDATA(:,3),GASDATA(:,1),Pr,'spline');
%         ht = interp1(GASDATA(:,3),GASDATA(:,2),Pr,'spline');
%         
%         % cp = dht/dTt
%         dTt = 0.1;
%         dht = interp1(GASDATA(:,1),GASDATA(:,2),Tt+dTt,'spline')-interp1(GASDATA(:,1),GASDATA(:,2),Tt,'spline');
%         cp = dht/dTt;
%                 
%         R = 287.05;
%         gamma = cp/(cp-R);
%         a = sqrt(gamma*R*Tt);
% end

% 
% Tt_ref = 100;
% Pt_ref = 101325;
% 
% switch choice 
% case 1 %knowns: f, Tt
%         [cp, gamma, R] = get_airproperties(f, Tt);
%         ht = cp*(Tt-Tt_ref);
%         Pr = exp(cp*log(Tt/Tt_ref)/R);
%         a = sqrt(gamma*R*Tt);
%         
% case 2 %knowns: f, ht
%     Tt = 0;
%     [cp, gamma, R] = get_airproperties(f, Tt);
%     Tt = ht/cp + Tt_ref;
%     Pr = exp(cp*log(Tt/Tt_ref)/R);
%     a = sqrt(gamma*R*Tt);
% 
% case 3 %knowns: f, Pr
%     Tt=0;
%     [cp, gamma, R] = get_airproperties(f, Tt);
%     Tt = Tt_ref*exp(R*log(Pr)/cp);
%     ht = cp*(Tt-Tt_ref);
%     a = sqrt(gamma*R*Tt);
% end
