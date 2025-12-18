function [out] = LLT(obj,in,refstring)
%MH switched off, contains a shitload of beun (e.g. angles, delta's etc.
%not generic)

% % % Preliminaries
% % %-% Note: sym and inc are created for checks at kink location ATR
% % RefWing     = obj.Aircraft.findPart(refstring);
% % EqWing      = equivalentWing(RefWing);
% % chords      = RefWing.getChords;
% % sym(1:3)    = RefWing.Sections.Symmetric;
% % inc(1:3)    = RefWing.Sections.Twist;
% % ne          = length(in.Flow);
% % 
% % %% Lift without power (with and without slipstream diameter areas)
% % out.L     = 2*in.qinf*(pi/4)*RefWing.Span^2*sind(in.PowerOff.epsw);
% % %out.LW    =   in.qinf*in.PowerOff.CLw*Wing.Area;
% % L_NE      = 2*in.qinf*((pi/4)*RefWing.Span^2 - ne*(pi/4)*in.DS^2)*sind(in.PowerOff.epsw);
% % 
% % % Abort function execution if no lift change is present, i.e. no slipstream
% % if L_NE == out.L
% %     disp('No update for main wing lift as slipstream is not affecting surface')
% %     return
% % end
% % %% Effective lift-curve slope of the wing section in slipstream
% % A_S         = in.DS^2/(in.DS*chords(2));
% % A_W         = RefWing.Span^2 / RefWing.Area;
% % A_Seff      = A_S + (A_W - A_S)*(in.Vinf/in.VS)^(A_W- A_S);
% % % Determine new lift curve slope based on equivalent wing area
% % CLa_Seff    = NACAFIG1098(obj,A_Seff,EqWing.Sweep(0.25));
% % 
% % % Effective angle of attack of the wing section in slipstream
% % if isequal(sym(2),1)
% %     alpha_0 = 0;
% % else 
% %     alpha_0 = -3;
% % end
% % 
% % % Change in zero-lift angle of attack due to flap extension
% % delta_alpha_0f = -9;
% % warning('Hardcoded angles of attack for zero lift angle')
% % 
% % % Angle of attack under the influence of the propeller slipstream
% % alpha_r     = in.alpha;
% % alpha_star  = atan(in.Vinf*sind(in.alpha)/(in.Vinf*cosd(in.alpha) + 0.5*in.DV));
% % 
% % % Slipstream effective angle of attack
% % alpha_s     = alpha_star + inc(2) - alpha_0 - delta_alpha_0f;
% % 
% % % Downwash angle in slipstream section
% % out.eps_s   = rad2deg(((2*rad2deg(CLa_Seff)) / (pi*A_Seff)) * sind(alpha_s));
% % 
% % % New lift in power-on condition
% % L_S             = ne*2*in.qs*(pi/4)*in.DS^2*sind(out.eps_s);
% % out.L   = L_NE + L_S;
end