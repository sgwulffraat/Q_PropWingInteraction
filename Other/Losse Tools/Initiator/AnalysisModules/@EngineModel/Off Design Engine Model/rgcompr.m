% --------------------------------------------------------------------
% function rgcompr(choice, Tt, f, M, (Tt_T), (Pt_P), MFP, V_sqTt)
% purpose: returns compressible air properties
% inputs:   choice 
%           Tt (total temperature)
%           f (fuel-air ratio)
%           M (Mach number)
%           Tt_T (isentropic Total temperature ratio)
%           Pt_P (isentropic Total pressure ratio)
%           MFP (mass flow parameter)
%           V_sqTt (Velocity over square-root of Total temperature)
% outputs:  same as inputs except for choice
%
% author: Erwin Kok
% --------------------------------------------------------------------

function [Tt, f, M, Tt_T, Pt_P, MFP, V_sqTt] = rgcompr(choice, Tt, f, M, Tt_T, Pt_P, MFP, V_sqTt)
global GASDATA

switch choice
    case 1 % knowns: Tt, f, M
        [Tt_T, Pt_P, MFP] = massfp(Tt, f, M);
        
        T = Tt/(Tt_T);
        [T, h, P, cp, R, gamma, a] = fair(1,f,T,0,0);
        
        V = M*a;
        V_sqTt = V/sqrt(Tt);
        
        
    case 2 % knowns: Tt, f, Tt_T
        [Tt, ht, Pt, cpt, Rt, gammat, at] = fair(1,f,Tt,0,0);
        T = Tt/(Tt_T);
        [T, h, P, cp, R, gamma, a] = fair(1,f,T,0,0);
        
        V_squared = 2*(ht-h);
        
        if (V_squared<0)
            M = 0;
            T = Tt;
            V_sqTt = 0;
        else
            M = sqrt(V_squared)/a;
            V_sqTt = sqrt(V_squared/Tt);
        end
        
        [Tt_T, Pt_P, MFP] = massfp(Tt, f, M);
                
                     
    case 3 % knowns: Tt, f, Pt_P
        [Tt, ht, Pt, cpt, Rt, gammat, at] = fair(1,f,Tt,0,0);
        P = Pt/(Pt_P);
        [T, h, P, cp, R, gamma, a] = fair(3,f,0,0,P);
        
        V_squared = 2*(ht-h);
        
        if (V_squared<0)
            M = 0;
            T = Tt;
            V_sqTt = 0;
        else
            M = sqrt(V_squared)/a;
            V_sqTt = sqrt(V_squared/Tt);
        end
        
        [Tt_T, Pt_P, MFP] = massfp(Tt, f, M);
      
    case 4 % knowns: Tt, f, MFP
        M=0.5;  
        delta_M = 0.1;
        [Tt_T, Pt_P, MFP0] = massfp(Tt, f, M);
        M=M+delta_M;
        [Tt_T, Pt_P, MFPn] = massfp(Tt, f, M);        
        MFP_error = MFPn-MFP0;
        while(abs(MFP_error) > 0.001)
            delta_M = (MFP-MFPn)/(MFPn-MFP0)*delta_M;
            MFP0 = MFPn;
            
            M=M+delta_M;
            [Tt_T, Pt_P, MFPn] = massfp(Tt, f, M);
        
            MFP_error = MFPn-MFP0;
        end

        T = Tt/(Tt_T);
        [T, h, P, cp, R, gamma, a] = fair(1,f,T,0,0);
        
        V = M*a;
        V_sqTt = V/sqrt(Tt);

    case 5 % knowns: Tt, f, V_sqTt
        M = 0.5;
        delta_M = 0.1;
        [Tt, f, M, Tt_t, Pt_P, MFP, V_sqTt0] = rgcompr(1,Tt,f,M,0,0,0,0);
        M = M + delta_M;
        [Tt, f, M, Tt_t, Pt_P, MFP, V_sqTtn] = rgcompr(1,Tt,f,M,0,0,0,0);
        V_sqTt_error = V_sqTtn - V_sqTt0;
        while abs(V_sqTt_error) > 0.001
            delta_M = (V_sqTt - V_sqTtn)/(V_sqTtn - V_sqTt0)*delta_M;
            V_sqTt0 = V_sqTtn;
            
            M = M + delta_M;
            [Tt, f, M, Tt_T, Pt_P, MFP, V_sqTtn] = rgcompr(1,Tt,f,M,0,0,0,0);
            
            V_sqTt_error = V_sqTtn - V_sqTt0;
        end

end


return

        
