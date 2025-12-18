function chords = getChords(obj)
%GETCHORDS Calculated the chords of all sections

N = length(obj.SectionPositions);
chords = zeros(1,N);
chords(1) = obj.RootChord;
for i = 2:N
    chords(i) = chords(i-1) * obj.Tapers(i-1);
end

end