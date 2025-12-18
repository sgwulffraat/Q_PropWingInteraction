function addSectionsOnWingStartEndArray(~, Wing, elevPosit)
% function to add sections to the wing for placing additional control
% surfaces

error(' This function is (besides hard to look at) not working\n with current Sections definition of the wing.')

% save the original values
origSectionPositions = Wing.SectionPositions; %
origTapers = Wing.Tapers;
origSweeps = Wing.SweepsLE;
origDihedrals = Wing.Dihedrals;
origTwists = Wing.Twists;
origTcRatios = Wing.TcRatios;
origSections = Wing.Sections;

if length(unique(origSections)) ~= 1
    fprintf(1,'The spanwise airfoil sections are changing\nThis is ignored in creating extra sections for the elevators, closest inboard section is used for the sections\n')
end

% check the input elevPosit if specified correctly
DifferenceElevStartEnd = diff(elevPosit,1,2);
if any(DifferenceElevStartEnd(:,1)<0) % see if the specified elevator position is defined on a positive range (=from inboard to outboard)
   error('The input vector elevPosit is not given correctly, start and endpoint in one row are not consecutive') 
end
for endRows = 1:size(elevPosit,1)
   if any(elevPosit(endRows+1:end,1)<elevPosit(endRows,2)) % see if specified elevator position are not overlapping each other
       error('The input vector elevPosit is not given correctly, start and endpoints are overlapping\n')
   end
end
if any(elevPosit(:,3)<1) || any(ceil(elevPosit(:,3)) ~= floor(elevPosit(:,3))) % check if number of elevators is positive || check if nr. of elevators is an integer
   error('The input vector elevPosit is not given correctly, the number of elevators is negative, or not an integer (3rd column)\n')
end

SpanSectionPositions = origSectionPositions;

for rows = 1:size(elevPosit,1);
    minNrElev = elevPosit(rows,3);
    startSpanElev = elevPosit(rows,1);
    endSpanElev = elevPosit(rows,2);
    oneSpanSection = (endSpanElev-startSpanElev)/minNrElev; % calculate the spanwise width of one section for control surfaces
    additionalSpanSectionPositions = zeros(1,minNrElev+1);  
    for i = 1:minNrElev+1;
       additionalSpanSectionPositions(1,i) = ((i-1)*oneSpanSection)+startSpanElev; % define the desired spanwise control positions
    end
    SectionsBeforeStart = SpanSectionPositions<startSpanElev;
    SectionsAfterEnd = SpanSectionPositions>endSpanElev;
    SpanSectionPositions = [SpanSectionPositions(SectionsBeforeStart) additionalSpanSectionPositions SpanSectionPositions(SectionsAfterEnd)]; % update the desired spanwise control positions with original positions before start
end

lengthSecPos = length(SpanSectionPositions);
SectionPositions = zeros(1,lengthSecPos);
Tapers = zeros(1,lengthSecPos-1);
Sweeps = zeros(1,lengthSecPos-1);
Dihedrals = zeros(1,lengthSecPos-1);
Twists = zeros(1,lengthSecPos);
TcRatios = zeros(1,lengthSecPos);
Sections = cell(1,lengthSecPos);

k = 1; % index of SpanSectionPositions, the artificial ones
j = 1; % index of origSectionPositions, the original ones
l = 1; % index of SectionPositions, the final ones
reachedEnd = false;
while ~reachedEnd
    % in this loop the original and desired/artificial positions are
    % compared and depending on their values, the artificial one or the
    % original one is placed in the final one (SectionPositions), such that
    % the desired number of sections is placed, while not changing the
    % original sections [with the sections, all other parameters are
    % changed, interpolated or copied accordingly]
   if origSectionPositions(j) == SpanSectionPositions(k)
       SectionPositions(l) = origSectionPositions(j); % no interpolation needed, as the section already exists
       Tapers(l) = origTapers(j);
       Sweeps(l) = origSweeps(j);
       Dihedrals(l) = origDihedrals(j);
       Twists(l) = origTwists(j);
       TcRatios(l) = origTcRatios(j);
       Sections(l) = origSections(j);
       j=j+1; % as the original one is placed, can look at next original one
       l=l+1; % as one place of final one is filled, can look a next place to be filled
   elseif origSectionPositions(j) > SpanSectionPositions(k) && origSectionPositions(j) < SpanSectionPositions(k+1)
       [~, idx] = min(abs([SpanSectionPositions(k) SpanSectionPositions(k+1)] - origSectionPositions(j))); % see if SpanPos lies closer to position k of to position k+1
       if idx == 1 % as the artificaial section lies closer to first original one, that one is copied for the final position
           SectionPositions(l) = origSectionPositions(j); % no interpolation needed, as the section already exists
           Tapers(l) = origTapers(j);
           Sweeps(l) = origSweeps(j);
           Dihedrals(l) = origDihedrals(j);
           Twists(l) = origTwists(j);
           TcRatios(l) = origTcRatios(j);
           Sections(l) = origSections(j);      
           j=j+1; % as the original one is placed, can look at next original one
           l=l+1; % as one place of final one is filled, can look a next place to be filled
       elseif idx == 2
           if k==l % if the current section and section k (belonging to idx=1) 
%                are the same, this should be filled and the next one should 
%                be placed/filled with section j (belonging to idx = 2)
               SectionPositions(l) = SpanSectionPositions(k);
               Tapers(l-1) = (SectionPositions(l)-SectionPositions(l-1))/(origSectionPositions(j)-SectionPositions(l-1))*origTapers(j-1)+...
                    (origSectionPositions(j)-SectionPositions(l))/(origSectionPositions(j)-SectionPositions(l-1));% take fractions of the taper to construct the new taper-ratios
               origTapers(j-1) = origTapers(j-1)/Tapers(l-1); % as a section is put in between two original ones, also the origTapers must be updated
               Tapers(l) = origTapers(j-1); 
               Sweeps(l) = origSweeps(j-1);
               Dihedrals(l) = origDihedrals(j-1);
% ------------- linear twist and TcRatio is ASSUMED below -----------------------------
               Twists(l) = origTwists(j-1)*((origSectionPositions(j)-SpanSectionPositions(k))/(origSectionPositions(j)-origSectionPositions(j-1))) ...
                   + origTwists(j)*((SpanSectionPositions(k)-origSectionPositions(j-1))/(origSectionPositions(j)-origSectionPositions(j-1)));
               TcRatios(l) = origTcRatios(j-1)*((origSectionPositions(j)-SpanSectionPositions(k))/(origSectionPositions(j)-origSectionPositions(j-1))) ...
                   + origTcRatios(j)*((SpanSectionPositions(k)-origSectionPositions(j-1))/(origSectionPositions(j)-origSectionPositions(j-1)));
               Sections(l) = origSections(j-1); 
%                if ~isequal(origSections{j-1},origSections{j})
%                    fprintf(1,'The sections are changing between span positions %1.2f and %1.2f, which is ignored. \n Section of span position %1.2f is kept for span positions %1.2f\n', origSectionPositions(j-1),origSectionPositions(j), origSectionPositions(j-1), SectionPositions(l))
%                end
%                go to next point and adjust this one too
               l=l+1; % as one place of final one is filled, can look a next place to be filled
               SectionPositions(l) = origSectionPositions(j);
               Tapers(l) = origTapers(j);
               Sweeps(l) = origSweeps(j);
               Dihedrals(l) = origDihedrals(j);
               Twists(l) = origTwists(j);
               TcRatios(l) = origTcRatios(j);
               Sections(l) = origSections(j);               
               j=j+1; % as the original one is placed, can look at next original one
               l=l+1; % as one place of final one is filled, can look at next place to be filled
           else
               SectionPositions(l) = origSectionPositions(j);
               Tapers(l) = origTapers(j);
               Sweeps(l) = origSweeps(j);
               Dihedrals(l) = origDihedrals(j);
               Twists(l) = origTwists(j);
               TcRatios(l) = origTcRatios(j);
               Sections(l) = origSections(j);               
               l=l+1; % as one place of final one is filled, can look a next place to be filled
               j=j+1; % as the original one is placed, can look at next original one
           end
       end
   elseif origSectionPositions(j) >= SpanSectionPositions(k+1) || origSectionPositions(j) == 1
       if k==l
           SectionPositions(l) = SpanSectionPositions(k);
           Tapers(l-1) = (SectionPositions(l)-SectionPositions(l-1))/(origSectionPositions(j)-SectionPositions(l-1))*origTapers(j-1)+...
               (origSectionPositions(j)-SectionPositions(l))/(origSectionPositions(j)-SectionPositions(l-1));% take fractions of the taper to construct the new taper-ratios
           origTapers(j-1) = origTapers(j-1)/Tapers(l-1); % as a section is put in between two original ones, also the origTapers must be updated
           Tapers(l) = origTapers(j-1); 
           Sweeps(l) = origSweeps(j-1);
           Dihedrals(l) = origDihedrals(j-1);
% % ------------- linear twist and TcRatio is ASSUMED below -----------------------------
           Twists(l) = origTwists(j-1)*((origSectionPositions(j)-SpanSectionPositions(k))/(origSectionPositions(j)-origSectionPositions(j-1))) ...
                   + origTwists(j)*((SpanSectionPositions(k)-origSectionPositions(j-1))/(origSectionPositions(j)-origSectionPositions(j-1)));
           TcRatios(l) = origTcRatios(j-1)*((origSectionPositions(j)-SpanSectionPositions(k))/(origSectionPositions(j)-origSectionPositions(j-1))) ...
                   + origTcRatios(j)*((SpanSectionPositions(k)-origSectionPositions(j-1))/(origSectionPositions(j)-origSectionPositions(j-1)));
           Sections(l) = origSections(j-1);
%            if ~isequal(origSections{j-1},origSections{j})
%                fprintf(1,'The sections are changing between span positions %1.2f and %1.2f, which is ignored. \n Section of span position %1.2f is kept for span positions %1.2f\n', origSectionPositions(j-1),origSectionPositions(j), origSectionPositions(j-1), SectionPositions(l))
%            end
           l=l+1; % as one place of final one is filled, can look a next place to be filled
       end
       k=k+1;
   elseif origSectionPositions(j) == SpanSectionPositions(k+1)
   k=k+1;
   end
   
   if (length(origSectionPositions)-j) == (length(SectionPositions)-l)
       SectionPositions(l:end) = origSectionPositions(j:end); % no interpolation needed, as sections are already created
       Tapers(l:end) = origTapers(j:end);
       Sweeps(l:end) = origSweeps(j:end);
       Dihedrals(l:end) = origDihedrals(j:end);
       Twists(l:end) = origTwists(j:end);
       TcRatios(l:end) = origTcRatios(j:end);
       Sections(l:end) = origSections(j:end);
       
       reachedEnd = true;
   end
   
   if k==(length(SpanSectionPositions)+1) && l==(length(SpanSectionPositions)+1) % if after performing l=l+1 (as above), l == number of span sections +1, then this function can stop
       reachedEnd = 1;
   end
end
   
Wing.SectionPositions = SectionPositions;
Wing.Tapers = Tapers;
Wing.Sweeps = Sweeps;
Wing.Dihedrals = Dihedrals;
Wing.Twists = Twists;
Wing.TcRatios = TcRatios;
Wing.Sections = Sections;
Wing.Tapers

end