.pragma library

function rank(candidates, query, limit) {
    const words = query.toLowerCase().trim().split(/\s+/).filter(word => word);
    const matches = [];
    for (const candidate of candidates) {
        let score = 0;
        for (const word of words) {
            if (candidate.name === word)
                score += 12;
            else if (candidate.name.startsWith(word))
                score += 8;
            else if (candidate.name.includes(word))
                score += 4;
            else if (candidate.terms.includes(word))
                score += 1;
            else {
                score = -1;
                break;
            }
        }
        if (score >= 0)
            matches.push({ candidate, score });
    }
    matches.sort((left, right) => right.score - left.score
        || left.candidate.title.localeCompare(right.candidate.title)
        || left.candidate.id.localeCompare(right.candidate.id));
    return matches.slice(0, limit).map(match => match.candidate);
}
