document.addEventListener('DOMContentLoaded', async () => {
    const latestContainer = document.getElementById('latest-container');
    const releasesGrid = document.getElementById('releases-grid');
    const latestHeroTemplate = document.getElementById('latest-hero-template');
    const releaseCardTemplate = document.getElementById('release-card-template');

    try {
        const response = await fetch('data/releases.json');
        if (!response.ok) throw new Error('Failed to load releases');
        
        const data = await response.json();
        const releases = data.releases || [];

        // Sort by version (descending) - assuming semantic versioning or similar
        releases.sort((a, b) => b.version.localeCompare(a.version, undefined, { numeric: true, sensitivity: 'base' }));

        if (releases.length === 0) {
            latestContainer.innerHTML = '<p class="text-slate-400">No releases found.</p>';
            releasesGrid.innerHTML = '';
            return;
        }

        // Render Latest
        const latest = releases[0];
        latestContainer.innerHTML = '';
        latestContainer.classList.remove('animate-pulse');
        latestContainer.appendChild(createHero(latest));

        // Render Previous
        releasesGrid.innerHTML = '';
        if (releases.length > 1) {
            releases.slice(1).forEach(release => {
                releasesGrid.appendChild(createCard(release));
            });
        } else {
            document.getElementById('previous-releases').classList.add('hidden');
        }

    } catch (error) {
        console.error(error);
        latestContainer.innerHTML = `<p class="text-red-400">Error loading releases: ${error.message}</p>`;
    }

    function createHero(release) {
        const clone = latestHeroTemplate.content.cloneNode(true);
        clone.querySelector('.version-text').textContent = `v${release.version}`;
        clone.querySelector('.date-text').textContent = `Released on ${release.date}`;
        
        const linksContainer = clone.querySelector('.links-container');
        addLinks(linksContainer, release.artifacts, true);
        
        return clone;
    }

    function createCard(release) {
        const clone = releaseCardTemplate.content.cloneNode(true);
        clone.querySelector('.version-text').textContent = `v${release.version}`;
        clone.querySelector('.date-text').textContent = release.date;
        
        const linksContainer = clone.querySelector('.links-container');
        addLinks(linksContainer, release.artifacts, false);
        
        return clone;
    }

    function addLinks(container, artifacts, isHero) {
        const linkMap = {
            'android_apk': { label: 'Android APK', icon: 'M12 18h.01M8 21h8a2 2 0 002-2V5a2 2 0 00-2-2H8a2 2 0 00-2 2v14a2 2 0 002 2z' },
            'android_aab': { label: 'Android Bundle', icon: 'M20 7l-8-4-8 4m16 0l-8 4m8-4v10l-8 4m0-10L4 7m8 4v10M4 7v10l8 4' },
            'linux_appimage': { label: 'Linux AppImage', icon: 'M5 12h14M5 12a2 2 0 01-2-2V6a2 2 0 012-2h14a2 2 0 012 2v4a2 2 0 01-2 2M5 12a2 2 0 00-2 2v4a2 2 0 002 2h14a2 2 0 002-2v-4a2 2 0 00-2-2m-2-4h.01M17 16h.01' },
            'linux_zip': { label: 'Linux ZIP', icon: 'M7 21h10a2 2 0 002-2V9.414a1 1 0 00-.293-.707l-5.414-5.414A1 1 0 0012.586 3H7a2 2 0 00-2 2v14a2 2 0 002 2z' }
        };

        const heroClass = "bg-primary hover:bg-blue-600 text-white px-6 py-3 rounded-lg font-bold flex items-center transition-colors shadow-lg shadow-blue-500/20";
        const cardClass = "flex items-center text-sm text-slate-300 hover:text-primary transition-colors py-2 border-b border-slate-800 last:border-0";

        Object.entries(artifacts).forEach(([key, url]) => {
            if (!url) return;
            const linkData = linkMap[key];
            if (!linkData) return;

            const a = document.createElement('a');
            a.href = url;
            a.className = isHero ? heroClass : cardClass;
            a.innerHTML = `
                <svg class="${isHero ? 'w-5 h-5 mr-3' : 'w-4 h-4 mr-2 text-slate-500'}" fill="none" stroke="currentColor" viewBox="0 0 24 24">
                    <path stroke-linecap="round" stroke-linejoin="round" stroke-width="2" d="${linkData.icon}"></path>
                </svg>
                ${linkData.label}
            `;
            container.appendChild(a);
        });
    }
});
