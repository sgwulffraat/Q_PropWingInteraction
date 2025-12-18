function x = BleedCooling(T01,mdotc,T02,mdotLH2,E)
    
%     equ       =  0;
    Thotin    =  T01;
    Tcoldin   =  T02;

    
    if T01 == 0
        
        Tcoldout        =  T02;
        Thotout         =  T01;
        
    else
        
%         while equ == 0
            gain        =  getAirProp(Thotin);
            cpain       =  gain(1);
            proH2       =  H2Prop(Tcoldin);
            cpLH2in     =  proH2;       % J/kg/K
            Chot        =  cpain*mdotc;
            Ccold       =  cpLH2in*mdotLH2;
            Cmin        =  min(Chot,Ccold);
            Cmax        =  max(Chot,Ccold);
            Thotout     =  Thotin-E*Cmax*(Thotin-Tcoldin)/Chot;
            Tcoldout    =  Tcoldin+E*Cmin*(Thotin-Tcoldin)/Ccold;
%             Qh          =  mdotc*cpain*(Thotin-Thotout);
%             Tcoldout    = (Qh/mdotLH2+cpLH2in*Tcoldin)/cpLH2out;
%             Qc          =  mdotLH2*cpLH2in*(Tcoldout-Tcoldin);
%             if abs(Tcoldout-Thotout)<1e-4
%                 equ     =  1;
%             else
%                 Thotin  =  Thotout;
%                 Tcoldin =  Tcoldout;
%             end
            
%         end
     
    end
    
    x = [Tcoldout,Thotout];
end