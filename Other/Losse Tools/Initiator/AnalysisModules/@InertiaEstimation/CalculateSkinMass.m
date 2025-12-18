% function M = CalculateSkinMass(obj,su,sv,Thickness,Span,SectionChord,Density)
function M = CalculateSkinMass(obj,Thickness,Surface,SectionChord,Density,FrontSparPosition,RearSparPosition)
% Function to determine the skin mass at spanwise stations, based on the
% work of T. Mutluay
% (D. Decloedt,2016)

%% Calculate the Height
% Call the EMWET results and set stations equal to those of EMWET
EMWETResults = obj.Controller.getModuleResults('EMWETWeight').(removeSpaces(Surface.Name)) ;   
Stations = EMWETResults.SpanPos;                                            
Nstations = length(Stations);
Chords = EMWETResults.Chord;

% Calculate the height at each section (root, kink, tip) (OLD METHOD)
% NChords = length(SectionChord);                                             
% if NChords == 3
%     HasKink = true;
%     kink = obj.Controller.getSetting('MainWingKinkLocation');
%     [~, idx] = min(abs(EMWETResults.SpanPos-kink));                         % Find kink station
%     L(1) = SectionChord(1)*(RearSparPosition(1)-FrontSparPosition(1));
%     L(2) = SectionChord(2)*(RearSparPosition(idx)-FrontSparPosition(idx));
%     L(3) = SectionChord(3)*(RearSparPosition(end)-FrontSparPosition(end));
% else
%     HasKink = false;
%     L(1) = SectionChord(1)*(RearSparPosition(1)-FrontSparPosition(1));
%     L(2) = SectionChord(2)*(RearSparPosition(end)-FrontSparPosition(end));
% end
% 
% % Get the arc length at all stations
% if HasKink 
%     H1 = linspace(L(1),L(2),idx);                                           % Find the skin lenght at stations up to kink
%     H2 = linspace(L(2),L(3),Nstations-idx);                                 % Find skin lenght at stations after kink
%     H = [H1,H2];                                                            % Append the skin lenghts
% else
%     H = linspace(L(1),L(2),Nstations);                                      % Find skin lenght at stations; [m]
% end
%H = [H(1),H,H(end)];                                                        % Add sections root-->station1, endstation-->tip

% Calculate the height at each section (root, kink, tip) NEW METHOD
H = zeros(1,Nstations);
for i=1:Nstations
H(i) = Chords(i)*(RearSparPosition(i)-FrontSparPosition(i));
end

%% Calculate the Thickness
L = Thickness ;                                                             % [m]
%L = [L(1),L,L(end)];                                                        % Add sections root-->station1, endstation-->tip

%% Calculate the Volume
Volume = zeros(1,Nstations-1);
for i = 1:Nstations-1
    % Calculate the Length
    h = Surface.Span/(2*Nstations);                                                 % [m]
    % Calculate the Volume
    Volume(i) = h/6*(L(i)*H(i)+(L(i)+L(i+1))*(H(i)+H(i+1))+L(i+1)*H(i+1));  % Eqn 3.36 Thesis T. Mutluay
end

TotalVolume = 2*sum(Volume) ;
M = TotalVolume*Density ;
end