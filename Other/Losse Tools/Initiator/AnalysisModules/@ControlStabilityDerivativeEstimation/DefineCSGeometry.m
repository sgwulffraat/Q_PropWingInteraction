function CS = DefineCSGeometry(obj,MainWing,HorizontalTail,VerticalTail,Canard,MainWingMeanChord,VerticalTailMeanChord,HorizontalTailMeanChord,CanardMeanChord,hasCanard,hasHorizontalTail) 
% % estimations only for A320-200, canard, tsa
% 
%% Aileron
% positions are taken as percent of main wing semi-span
Aileron_InboardSpan = m2ft(14.7444);
Aileron_InboardPosition = Aileron_InboardSpan/(MainWing.Span/2) ;
Aileron_OutboardSpan = m2ft(17.71);
Aileron_OutboardPosition = Aileron_OutboardSpan/(MainWing.Span/2) ;
Aileron_Span = Aileron_OutboardSpan-Aileron_InboardSpan ;

% aileron inboard and outboard chord
Aileron_OutboardChord = m2ft(0.7076) ;
Aileron_InboardChord = m2ft(0.7076) ;
Aileron_MeanChord = Aileron_InboardChord*2/3*(1+Aileron_OutboardChord/Aileron_InboardChord+(Aileron_OutboardChord/Aileron_InboardChord)^2)/(1+Aileron_OutboardChord/Aileron_InboardChord) ;

Aileron_LeftDeflection = 20;
Aileron_RightDeflection = 20;

Aileron = struct('InboardPosition',Aileron_InboardPosition,'OutboardPosition',Aileron_OutboardPosition,'Span',Aileron_Span,'Chord',Aileron_MeanChord,'LeftDeflection',Aileron_LeftDeflection,'RightDeflection',Aileron_RightDeflection);

%% Rudder
% positions given as percent of vertical tail span
Rudder_InboardSpan= m2ft(1.04);
Rudder_InboardPosition = Rudder_InboardSpan/VerticalTail.Span ;
Rudder_OutboardSpan = m2ft(7.378);
Rudder_OutboardPosition = Rudder_OutboardSpan/VerticalTail.Span ;

Rudder_Span = Rudder_OutboardSpan-Rudder_InboardSpan;

Rudder_OutboardChord = m2ft(0.76) ;
Rudder_InboardChord = m2ft(2.4) ;
Rudder_MeanChord = Rudder_InboardChord*2/3*(1+Rudder_OutboardChord/Rudder_InboardChord+(Rudder_OutboardChord/Rudder_InboardChord)^2)/(1+Rudder_OutboardChord/Rudder_InboardChord) ;

Deflection = 32 ;
Rudder = struct('InboardPosition',Rudder_InboardPosition,'OutboardPosition',Rudder_OutboardPosition,'Span',Rudder_Span,'Chord',Rudder_MeanChord,'Deflection',Deflection);

%% Elevator
if hasHorizontalTail
% positions given as percent of horizontal tail semi-span
Elevator_InboardSpan = m2ft(1.0836) ;
Elevator_InboardPosition = Elevator_InboardSpan/(HorizontalTail.Span/2) ;
Elevator_OutboardSpan = HorizontalTail.Span/2;
Elevator_OutboardPosition = Elevator_OutboardSpan/(HorizontalTail.Span/2) ;

Elevator_Span = Elevator_OutboardSpan-Elevator_InboardSpan ;

Elevator_InboardChord = m2ft(1.306) ; 
Elevator_OutboardChord = m2ft(0.48) ;
Elevator_MeanChord = Elevator_InboardChord*2/3*(1+Elevator_OutboardChord/Elevator_InboardChord+(Elevator_OutboardChord/Elevator_InboardChord)^2)/(1+Elevator_OutboardChord/Elevator_InboardChord) ;

Deflection = -24;

Elevator = struct('InboardPosition',Elevator_InboardPosition,'OutboardPosition',Elevator_OutboardPosition,'Span',Elevator_Span,'Chord',Elevator_MeanChord,'Deflection',Deflection);
else
Elevator = struct('InboardPosition',0,'OutboardPosition',0,'Span',0,'Chord',0,'Deflection',0);
end


%% Canard control
if hasCanard
CanardControl_InboardPosition = 0.4;
CanardControl_OutboardPosition = 1 ;
CanardControl_Span = (CanardControl_OutboardPosition-CanardControl_InboardPosition)*Canard.Span/2;

CanardControl_MeanChord = CanardMeanChord*0.3 ;

Deflection = 24; 

CanardControl = struct('InboardPosition',CanardControl_InboardPosition,'OutboardPosition',CanardControl_OutboardPosition,'Span',CanardControl_Span,'Chord',CanardControl_MeanChord,'Deflection',Deflection);
else
CanardControl = struct('InboardPosition',0,'OutboardPosition',0,'Span',0,'Chord',0,'Deflection',0);
end

CS = struct('Aileron',Aileron,'Rudder',Rudder,'Elevator',Elevator,'CanardControl',CanardControl);
% 
% %% Aileron
% % positions are taken as percent of main wing semi-span
% Aileron_InboardSpan = m2ft(8.56);
% Aileron_InboardPosition = Aileron_InboardSpan/MainWing.Span/2 ;
% Aileron_OutboardSpan = m2ft(13.077);
% Aileron_OutboardPosition = Aileron_OutboardSpan/MainWing.Span/2 ;
% Aileron_Span = Aileron_OutboardSpan-Aileron_InboardSpan ;
% 
% % calculate the aileron inboard and outboard chord
% EMWETResults = obj.Controller.getModuleResults('EMWETWeight').MainWing; 
% SectionChords = EMWETResults.Chord*3.28084 ; %in feet
% Ywingstation = EMWETResults.SpanPos ;
% 
% [~,Tout] = min(abs(Aileron_OutboardPosition-Ywingstation));
% SLout = Ywingstation(Tout);
% rowout = find(Ywingstation==SLout) ;
% Aileron_OutboardChord = SectionChords(rowout)*0.46 ;
% 
% [~,Tin] = min(abs(Aileron_InboardPosition-Ywingstation));
% SLin = Ywingstation(Tin);
% rowin = find(Ywingstation==SLin) ;
% Aileron_InboardChord = SectionChords(rowin)*0.767 ;
% 
% Aileron_MeanChord = Aileron_InboardChord*2/3*(1+Aileron_OutboardChord/Aileron_InboardChord+(Aileron_OutboardChord/Aileron_InboardChord)^2)/(1+Aileron_OutboardChord/Aileron_InboardChord) ;
% Aileron_LeftDeflection = 20;
% Aileron_RightDeflection = 20;
% Aileron = struct('InboardPosition',Aileron_InboardPosition,'OutboardPosition',Aileron_OutboardPosition,'Span',Aileron_Span,'Chord',Aileron_MeanChord,'LeftDeflection',Aileron_LeftDeflection,'RightDeflection',Aileron_RightDeflection);
% 
% %% Rudder
% % positions given as percent of vertical tail span
% Rudder_InboardPosition = 0.1;
% Rudder_OutboardPosition = 0.9;
% Rudder_Span = (Rudder_OutboardPosition-Rudder_InboardPosition)*VerticalTail.Span;
% Rudder_MeanChord = VerticalTailMeanChord*0.3;
% Deflection = 26 ;
% Rudder = struct('InboardPosition',Rudder_InboardPosition,'OutboardPosition',Rudder_OutboardPosition,'Span',Rudder_Span,'Chord',Rudder_MeanChord,'Deflection',Deflection);
% 
% %% Elevator
% if hasHorizontalTail
% % positions given as percent of horizontal tail semi-span
% Elevator_InboardSpan = m2ft(0.291) ;
% Elevator_InboardPosition = Elevator_InboardSpan/HorizontalTail.Span/2 ;
% Elevator_OutboardSpan = m2ft(4.32);
% Elevator_OutboardPosition = Elevator_OutboardSpan/HorizontalTail.Span/2 ;
% Elevator_Span = Elevator_OutboardSpan-Elevator_InboardSpan ;
% Elevator_InboardChord = m2ft(0.988) ; %could be better to change
% Elevator_OutboardChord = m2ft(0.46) ;
% Elevator_MeanChord = Elevator_InboardChord*2/3*(1+Elevator_OutboardChord/Elevator_InboardChord+(Elevator_OutboardChord/Elevator_InboardChord)^2)/(1+Elevator_OutboardChord/Elevator_InboardChord) ;
% Deflection = 24;
% Elevator = struct('InboardPosition',Elevator_InboardPosition,'OutboardPosition',Elevator_OutboardPosition,'Span',Elevator_Span,'Chord',Elevator_MeanChord,'Deflection',Deflection);
% else
% Elevator = struct('InboardPosition',0,'OutboardPosition',0,'Span',0,'Chord',0,'Deflection',0);
% end
% 
% 
% %% Canard control
% if hasCanard
% CanardControl_InboardPosition = 0.1;
% CanardControl_OutboardPosition = 0.4 ;
% CanardControl_Span = (CanardControl_OutboardPosition-CanardControl_InboardPosition)*Canard.Span/2;
% CanardControl_MeanChord = CanardMeanChord*0.3 ;
% Deflection = 0; 
% CanardControl = struct('InboardPosition',CanardControl_InboardPosition,'OutboardPosition',CanardControl_OutboardPosition,'Span',CanardControl_Span,'Chord',CanardControl_MeanChord,'Deflection',Deflection);
% else
% CanardControl = struct('InboardPosition',0,'OutboardPosition',0,'Span',0,'Chord',0,'Deflection',0);
% 
% CS = struct('Aileron',Aileron,'Rudder',Rudder,'Elevator',Elevator,'CanardControl',CanardControl);
end
