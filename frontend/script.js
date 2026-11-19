/* ==============================================================================
   FlavorMatch Frontend Application Logic
   Connects to Flask Backend APIs which query MySQL directly.
   ============================================================================== */

// State
let currentUser = null;
let familyMembers = [];
let activeMemberId = null;
let currentFoods = [];
let selectedFoodIdsForMeal = new Set();
let activeMealType = 'Breakfast';

// Image catalog fallback mapper for high quality visuals
const FOOD_IMAGES = {
  'Paneer Butter Masala': 'https://images.unsplash.com/photo-1631452180519-c014fe946bc7?auto=format&fit=crop&w=400&q=80',
  'Vegetable Biryani': 'https://images.unsplash.com/photo-1563379091339-03b21ab4a4f8?auto=format&fit=crop&w=400&q=80',
  'Dal Makhani': 'https://images.unsplash.com/photo-1546833999-b9f581a1996d?auto=format&fit=crop&w=400&q=80',
  'Grilled Salad': 'https://images.unsplash.com/photo-1540420773420-3366772f4999?auto=format&fit=crop&w=400&q=80',
  'Vegetable Khichdi': 'https://images.unsplash.com/photo-1512621776951-a57141f2eefd?auto=format&fit=crop&w=400&q=80',
  'Quinoa Salad': 'https://images.unsplash.com/photo-1505253716362-afaea1d3d1af?auto=format&fit=crop&w=400&q=80',
  'Moong Dal Chilla': 'https://images.unsplash.com/photo-1626777552726-4a6b54c97e46?auto=format&fit=crop&w=400&q=80',
  'Oats with Fruits & Nuts': 'https://images.unsplash.com/photo-1517673132405-a56a62b18caf?auto=format&fit=crop&w=400&q=80',
  'Paneer Tikka': 'https://images.unsplash.com/photo-1599488615731-7e5c2823ff28?auto=format&fit=crop&w=400&q=80',
  'Fruit Bowl': 'https://images.unsplash.com/photo-1519996529931-28324d5a630e?auto=format&fit=crop&w=400&q=80',
  'Palak Paneer': 'https://images.unsplash.com/photo-1589301760014-d929f3979dbc?auto=format&fit=crop&w=400&q=80',
  'Mixed Vegetable Curry': 'https://images.unsplash.com/photo-1546833998-877b37c2e5c6?auto=format&fit=crop&w=400&q=80',
  'Dal Tadka with Jeera Rice': 'https://images.unsplash.com/photo-1546833999-b9f581a1996d?auto=format&fit=crop&w=400&q=80',
  'Chole Bhature': 'https://images.unsplash.com/photo-1626777552726-4a6b54c97e46?auto=format&fit=crop&w=400&q=80',
  'Crispy French Fries': 'https://images.unsplash.com/photo-1576107232684-1279f3908594?auto=format&fit=crop&w=400&q=80',
  'Cheese Pizza Slice': 'https://images.unsplash.com/photo-1534308983496-4fabb1a015ee?auto=format&fit=crop&w=400&q=80',
  'Veg Burger with Mayo': 'https://images.unsplash.com/photo-1568901346375-23c9450c58cd?auto=format&fit=crop&w=400&q=80',
  'Idli with Sambar & Chutney': 'https://images.unsplash.com/photo-1589301760014-d929f3979dbc?auto=format&fit=crop&w=400&q=80',
  'default': 'https://images.unsplash.com/photo-1498837167922-ddd27525d352?auto=format&fit=crop&w=400&q=80'
};

function getFoodImage(name) {
  return FOOD_IMAGES[name] || FOOD_IMAGES['default'];
}

// Initializer
document.addEventListener('DOMContentLoaded', async () => {
  // If we are on dashboard.html
  if (document.getElementById('page-dashboard')) {
    initDashboard();
  }
});

async function initDashboard() {
  setupNavigation();
  setupEventListeners();
  
  // Set today's date in meal log
  const today = new Date().toISOString().split('T')[0];
  const dateInput = document.getElementById('mealLogDate');
  if (dateInput) dateInput.value = today;

  // Check auth session
  await checkAuth();
  await loadMembers();
  await loadDashboardStats();
  await loadCatalogue();
}

// Check session
async function checkAuth() {
  try {
    const res = await fetch('/api/auth/current-user');
    const data = await res.json();
    if (!data.authenticated) {
      window.location.href = 'index.html';
      return;
    }
    currentUser = data;

    // Update UI
    const nameEl = document.getElementById('userDisplayName');
    const roleEl = document.getElementById('userDisplayRole');
    const avatarEl = document.getElementById('userAvatar');
    const welcomeEl = document.getElementById('dashWelcomeText');

    if (currentUser.user_type === 'member') {
      nameEl.textContent = currentUser.member_name;
      roleEl.textContent = `${currentUser.family_name} (Member)`;
      avatarEl.textContent = currentUser.member_name.charAt(0).toUpperCase();
      if (welcomeEl) welcomeEl.textContent = `Welcome back, ${currentUser.member_name}! 👋`;
      activeMemberId = currentUser.member_id;
    } else {
      nameEl.textContent = currentUser.family_name;
      roleEl.textContent = 'Family Account';
      avatarEl.textContent = currentUser.family_name.charAt(0).toUpperCase();
      if (welcomeEl) welcomeEl.textContent = `Welcome back, ${currentUser.family_name}! 👋`;
    }
  } catch (e) {
    console.error('Auth verification error:', e);
  }
}

// Navigation between sections
function setupNavigation() {
  const menuLinks = document.querySelectorAll('.sidebar-menu a');
  menuLinks.forEach(link => {
    link.addEventListener('click', (e) => {
      e.preventDefault();
      const page = link.getAttribute('data-page');
      navigateTo(page);
    });
  });
}

function navigateTo(pageId) {
  // Update sidebar active link
  document.querySelectorAll('.sidebar-menu a').forEach(a => {
    if (a.getAttribute('data-page') === pageId) {
      a.classList.add('active');
    } else {
      a.classList.remove('active');
    }
  });

  // Hide all sections
  document.querySelectorAll('.page-container').forEach(sec => {
    sec.style.display = 'none';
  });

  // Show target section
  const target = document.getElementById(`page-${pageId}`);
  if (target) {
    target.style.display = 'block';
  }

  // Trigger page-specific data loads
  if (pageId === 'dashboard') loadDashboardStats();
  if (pageId === 'members') loadMembers();
  if (pageId === 'catalogue') loadCatalogue();
  if (pageId === 'recommendations') loadRecommendations();
  if (pageId === 'family-rec') loadFamilyRecommendations();
  if (pageId === 'meal-logging') loadMealLoggingPicker();
  if (pageId === 'history') loadMealHistory();
  if (pageId === 'analytics') loadAnalytics();
}

// Global Event Listeners
function setupEventListeners() {
  // Logout
  const logoutBtn = document.getElementById('logoutBtn');
  if (logoutBtn) {
    logoutBtn.addEventListener('click', async () => {
      await fetch('/api/auth/logout', { method: 'POST' });
      window.location.href = 'index.html';
    });
  }

  // Active Member Change
  const activeMemberSelect = document.getElementById('activeMemberSelect');
  if (activeMemberSelect) {
    activeMemberSelect.addEventListener('change', (e) => {
      activeMemberId = parseInt(e.target.value);
      // Refresh current page context
      const activeLink = document.querySelector('.sidebar-menu a.active');
      if (activeLink) {
        navigateTo(activeLink.getAttribute('data-page'));
      }
    });
  }

  // Add Member Modal
  const openAddMemberBtn = document.getElementById('openAddMemberBtn');
  if (openAddMemberBtn) {
    openAddMemberBtn.addEventListener('click', () => {
      document.getElementById('addMemberModal').classList.add('active');
    });
  }

  const addMemberForm = document.getElementById('addMemberForm');
  if (addMemberForm) {
    addMemberForm.addEventListener('submit', handleAddMember);
  }

  // Catalogue Filters
  const searchInput = document.getElementById('foodSearchInput');
  if (searchInput) {
    searchInput.addEventListener('input', debounce(() => loadCatalogue(), 300));
  }

  const tagButtons = document.querySelectorAll('#catalogueFilterTags .tag-btn');
  tagButtons.forEach(btn => {
    btn.addEventListener('click', () => {
      tagButtons.forEach(b => b.classList.remove('active'));
      btn.classList.add('active');
      loadCatalogue();
    });
  });

  // Meal Type selector buttons
  const mealTypeButtons = document.querySelectorAll('.meal-type-btn');
  mealTypeButtons.forEach(btn => {
    btn.addEventListener('click', () => {
      mealTypeButtons.forEach(b => b.classList.remove('active'));
      btn.classList.add('active');
      activeMealType = btn.getAttribute('data-type');
    });
  });

  // Meal Log Form submit
  const mealLogForm = document.getElementById('mealLogForm');
  if (mealLogForm) {
    mealLogForm.addEventListener('submit', handleSaveMeal);
  }

  // Recommendations Healthy checkbox
  const recHealthyCheckbox = document.getElementById('recHealthyOnlyCheckbox');
  if (recHealthyCheckbox) {
    recHealthyCheckbox.addEventListener('change', () => loadRecommendations());
  }

  const famRecHealthyCheckbox = document.getElementById('familyRecHealthyOnlyCheckbox');
  if (famRecHealthyCheckbox) {
    famRecHealthyCheckbox.addEventListener('change', () => loadFamilyRecommendations());
  }
}

// ------------------------------------------------------------------------------
// Members Management
// ------------------------------------------------------------------------------
async function loadMembers() {
  try {
    const res = await fetch('/api/members/');
    const data = await res.json();
    if (!res.ok) throw new Error(data.error);

    familyMembers = data.members || [];
    
    // Update active member selector in topbar
    const select = document.getElementById('activeMemberSelect');
    if (select) {
      select.innerHTML = '';
      familyMembers.forEach(m => {
        const opt = document.createElement('option');
        opt.value = m.member_id;
        opt.textContent = `${m.member_name} (${m.gender}, ${m.age}y)`;
        if (activeMemberId && activeMemberId === m.member_id) {
          opt.selected = true;
        }
        select.appendChild(opt);
      });

      if (!activeMemberId && familyMembers.length > 0) {
        activeMemberId = familyMembers[0].member_id;
      }
    }

    // Render Members Table
    const tbody = document.getElementById('membersTableBody');
    if (tbody) {
      tbody.innerHTML = '';
      if (familyMembers.length === 0) {
        tbody.innerHTML = '<tr><td colspan="8" style="text-align:center; padding:24px;">No members added yet. Click "+ Add Member" to get started!</td></tr>';
        return;
      }

      familyMembers.forEach(m => {
        const tr = document.createElement('tr');
        tr.innerHTML = `
          <td><strong>#${m.member_id}</strong></td>
          <td><strong>${escapeHtml(m.member_name)}</strong></td>
          <td>${m.age}</td>
          <td>${escapeHtml(m.gender)}</td>
          <td>${escapeHtml(m.email)}</td>
          <td><span class="food-badge badge-healthy" style="position:static;">${m.total_preferences} set</span></td>
          <td>${m.total_meals_logged} meals</td>
          <td>
            <button class="btn btn-sm btn-secondary" onclick="deleteMember(${m.member_id})" style="color:#C62828;">Delete</button>
          </td>
        `;
        tbody.appendChild(tr);
      });
    }

    const dashFamilyMembers = document.getElementById('dashFamilyMembers');
    if (dashFamilyMembers) dashFamilyMembers.textContent = familyMembers.length;

  } catch (err) {
    console.error('Error loading members:', err);
  }
}

async function handleAddMember(e) {
  e.preventDefault();
  const payload = {
    member_name: document.getElementById('addMemberName').value.trim(),
    age: document.getElementById('addMemberAge').value,
    gender: document.getElementById('addMemberGender').value,
    email: document.getElementById('addMemberEmail').value.trim(),
    password: document.getElementById('addMemberPassword').value
  };

  try {
    const res = await fetch('/api/members/', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(payload)
    });
    const data = await res.json();
    if (res.ok) {
      showToast('Member added successfully!', 'success');
      closeAddMemberModal();
      document.getElementById('addMemberForm').reset();
      await loadMembers();
      await loadDashboardStats();
    } else {
      showToast(data.error || 'Failed to add member', 'error');
    }
  } catch (err) {
    showToast('Failed to connect to backend', 'error');
  }
}

async function deleteMember(memberId) {
  if (!confirm('Are you sure you want to remove this member? This will delete their preferences and meal records (CASCADE).')) return;
  try {
    const res = await fetch(`/api/members/${memberId}`, { method: 'DELETE' });
    const data = await res.json();
    if (res.ok) {
      showToast('Member deleted', 'success');
      await loadMembers();
      await loadDashboardStats();
    } else {
      showToast(data.error || 'Failed to delete member', 'error');
    }
  } catch (err) {
    showToast('Error deleting member', 'error');
  }
}

function closeAddMemberModal() {
  document.getElementById('addMemberModal').classList.remove('active');
}

// ------------------------------------------------------------------------------
// Food Catalogue & Preferences
// ------------------------------------------------------------------------------
async function loadCatalogue() {
  const grid = document.getElementById('foodsGrid');
  if (!grid) return;

  const search = document.getElementById('foodSearchInput')?.value.trim() || '';
  const activeTag = document.querySelector('#catalogueFilterTags .tag-btn.active')?.getAttribute('data-filter') || 'All';

  let url = `/api/foods/?search=${encodeURIComponent(search)}`;
  if (activeMemberId) url += `&member_id=${activeMemberId}`;

  if (activeTag === 'Healthy' || activeTag === 'Junk') {
    url += `&health_category=${encodeURIComponent(activeTag)}`;
  } else if (activeTag !== 'All') {
    url += `&cuisine=${encodeURIComponent(activeTag)}`;
  }

  try {
    const res = await fetch(url);
    const data = await res.json();
    if (!res.ok) throw new Error(data.error);

    currentFoods = data.foods || [];
    grid.innerHTML = '';

    if (currentFoods.length === 0) {
      grid.innerHTML = '<p style="grid-column: 1/-1; text-align: center; padding: 40px; color: #718274;">No food items found matching your filters.</p>';
      return;
    }

    currentFoods.forEach(food => {
      const card = document.createElement('div');
      card.className = 'food-card';

      const badgeClass = food.health_category === 'Healthy' ? 'badge-healthy' :
                         (food.health_category === 'Junk' ? 'badge-junk' : 'badge-moderate');

      const isLike = food.user_preference === 'Like';
      const isDislike = food.user_preference === 'Dislike';

      card.innerHTML = `
        <div class="food-img-wrap">
          <img src="${getFoodImage(food.food_name)}" alt="${escapeHtml(food.food_name)}" class="food-img">
          <span class="food-badge ${badgeClass}">${escapeHtml(food.health_category)}</span>
        </div>
        <div class="food-body">
          <div class="food-name">${escapeHtml(food.food_name)}</div>
          <div class="food-meta">${escapeHtml(food.cuisine_type)} • ~${food.calories} kcal</div>
          <div class="food-desc">${escapeHtml(food.description || '')}</div>
          <div class="food-actions">
            <button class="pref-btn ${isLike ? 'active-like' : ''}" onclick="togglePreference(${food.food_id}, 'Like')">
              👍 ${isLike ? 'Liked' : 'Like'}
            </button>
            <button class="pref-btn ${isDislike ? 'active-dislike' : ''}" onclick="togglePreference(${food.food_id}, 'Dislike')">
              👎 ${isDislike ? 'Disliked' : 'Dislike'}
            </button>
          </div>
        </div>
      `;
      grid.appendChild(card);
    });

  } catch (err) {
    console.error('Error loading foods:', err);
  }
}

async function togglePreference(foodId, type) {
  if (!activeMemberId) {
    showToast('Please add/select a member first', 'error');
    return;
  }

  try {
    const res = await fetch('/api/preferences/', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        member_id: activeMemberId,
        food_id: foodId,
        preference_type: type
      })
    });
    const data = await res.json();
    if (res.ok) {
      showToast(data.message, 'success');
      loadCatalogue();
      loadDashboardStats();
    } else {
      showToast(data.error || 'Failed to update preference', 'error');
    }
  } catch (e) {
    showToast('Failed to save preference', 'error');
  }
}

// ------------------------------------------------------------------------------
// Meal Logging (Multi-item ACID Transaction)
// ------------------------------------------------------------------------------
async function loadMealLoggingPicker() {
  const picker = document.getElementById('mealFoodPicker');
  if (!picker) return;

  try {
    const res = await fetch('/api/foods/');
    const data = await res.json();
    const foods = data.foods || [];

    picker.innerHTML = '';
    foods.forEach(food => {
      const card = document.createElement('div');
      card.className = `picker-card ${selectedFoodIdsForMeal.has(food.food_id) ? 'selected' : ''}`;
      card.setAttribute('data-id', food.food_id);

      card.innerHTML = `
        <div class="check-badge">✓</div>
        <img src="${getFoodImage(food.food_name)}" alt="${escapeHtml(food.food_name)}">
        <div class="p-name">${escapeHtml(food.food_name)}</div>
        <div class="p-cal">~${food.calories} kcal</div>
      `;

      card.addEventListener('click', () => {
        if (selectedFoodIdsForMeal.has(food.food_id)) {
          selectedFoodIdsForMeal.delete(food.food_id);
          card.classList.remove('selected');
        } else {
          selectedFoodIdsForMeal.add(food.food_id);
          card.classList.add('selected');
        }
      });

      picker.appendChild(card);
    });
  } catch (e) {
    console.error('Error loading food picker:', e);
  }
}

async function handleSaveMeal(e) {
  e.preventDefault();
  if (!activeMemberId) {
    showToast('Please select or add an active member first', 'error');
    return;
  }

  if (selectedFoodIdsForMeal.size === 0) {
    showToast('Please select at least one food dish from the catalogue above', 'error');
    return;
  }

  const mealDate = document.getElementById('mealLogDate').value;
  const quantity = document.getElementById('mealLogQuantity').value;

  const items = Array.from(selectedFoodIdsForMeal).map(id => ({
    food_id: id,
    quantity: quantity
  }));

  try {
    const res = await fetch('/api/meals/log', {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        member_id: activeMemberId,
        meal_type: activeMealType,
        meal_date: mealDate,
        items: items
      })
    });
    const data = await res.json();
    if (res.ok) {
      showToast(`Success! Meal logged with ${items.length} dishes into MySQL.`, 'success');
      // Reset selections
      selectedFoodIdsForMeal.clear();
      document.querySelectorAll('.picker-card.selected').forEach(c => c.classList.remove('selected'));
      navigateTo('history');
    } else {
      showToast(data.error || 'Failed to log meal', 'error');
    }
  } catch (err) {
    showToast('Error connecting to backend during transaction', 'error');
  }
}

// ------------------------------------------------------------------------------
// Recommendations (Personalized via MySQL Stored Procedure)
// ------------------------------------------------------------------------------
async function loadRecommendations() {
  const grid = document.getElementById('recommendationsGrid');
  if (!grid) return;

  if (!activeMemberId) {
    grid.innerHTML = '<p style="grid-column:1/-1; text-align:center; padding: 40px;">Select or add a family member to see tailored recommendations.</p>';
    return;
  }

  const healthyOnly = document.getElementById('recHealthyOnlyCheckbox')?.checked || false;

  try {
    const res = await fetch(`/api/recommendations/individual?member_id=${activeMemberId}&healthy_only=${healthyOnly}`);
    const data = await res.json();
    if (!res.ok) throw new Error(data.error);

    const recs = data.recommendations || [];
    grid.innerHTML = '';

    if (recs.length === 0) {
      grid.innerHTML = `
        <div style="grid-column: 1/-1; text-align: center; padding: 48px; background: #fff; border-radius: 14px; border: 1px solid var(--border-light);">
          <h3>No recommendations found right now</h3>
          <p style="color: #718274; margin-top: 8px;">All suitable foods may have been eaten in the last 3 days or marked as dislike. Try unchecking 'Healthy Only'!</p>
        </div>
      `;
      return;
    }

    recs.forEach(food => {
      const card = document.createElement('div');
      card.className = 'food-card';

      const badgeClass = food.health_category === 'Healthy' ? 'badge-healthy' :
                         (food.health_category === 'Junk' ? 'badge-junk' : 'badge-moderate');

      card.innerHTML = `
        <div class="food-img-wrap">
          <img src="${getFoodImage(food.food_name)}" alt="${escapeHtml(food.food_name)}" class="food-img">
          <span class="food-badge ${badgeClass}">${escapeHtml(food.health_category)}</span>
        </div>
        <div class="food-body">
          <div class="food-name">${escapeHtml(food.food_name)}</div>
          <div class="food-meta">${escapeHtml(food.cuisine_type)} • ~${food.calories} kcal</div>
          <div style="font-size: 0.8rem; font-weight: 700; color: var(--primary-green); margin-bottom: 8px;">
            Why? ${escapeHtml(food.reason || 'Recommended')}
          </div>
          <div class="food-desc">${escapeHtml(food.description || '')}</div>
          <button class="btn btn-primary btn-sm btn-block" onclick="quickLogThisFood(${food.food_id})">
            + Add to Meal
          </button>
        </div>
      `;
      grid.appendChild(card);
    });

  } catch (err) {
    console.error('Error loading recommendations:', err);
  }
}

// ------------------------------------------------------------------------------
// Family Recommendations
// ------------------------------------------------------------------------------
async function loadFamilyRecommendations() {
  const grid = document.getElementById('familyRecsGrid');
  if (!grid) return;

  const healthyOnly = document.getElementById('familyRecHealthyOnlyCheckbox')?.checked || false;

  try {
    const res = await fetch(`/api/recommendations/family?healthy_only=${healthyOnly}`);
    const data = await res.json();
    if (!res.ok) throw new Error(data.error);

    const recs = data.recommendations || [];
    grid.innerHTML = '';

    if (recs.length === 0) {
      grid.innerHTML = `
        <div style="grid-column: 1/-1; text-align: center; padding: 48px; background: #fff; border-radius: 14px; border: 1px solid var(--border-light);">
          <h3>No matching family dishes found</h3>
          <p style="color: #718274; margin-top: 8px;">All dishes may conflict with member dislikes or recent eating history.</p>
        </div>
      `;
      return;
    }

    recs.forEach(food => {
      const card = document.createElement('div');
      card.className = 'food-card';

      const badgeClass = food.health_category === 'Healthy' ? 'badge-healthy' :
                         (food.health_category === 'Junk' ? 'badge-junk' : 'badge-moderate');

      card.innerHTML = `
        <div class="food-img-wrap">
          <img src="${getFoodImage(food.food_name)}" alt="${escapeHtml(food.food_name)}" class="food-img">
          <span class="food-badge ${badgeClass}">${escapeHtml(food.health_category)}</span>
        </div>
        <div class="food-body">
          <div class="food-name">${escapeHtml(food.food_name)}</div>
          <div class="food-meta">${escapeHtml(food.cuisine_type)} • ~${food.calories} kcal</div>
          <div style="font-size: 0.8rem; font-weight: 700; color: var(--primary-green); margin-bottom: 8px;">
            ${food.family_likes_count > 0 ? `⭐ Liked by ${food.family_likes_count} members` : 'Family friendly choice'}
          </div>
          <div class="food-desc">${escapeHtml(food.description || '')}</div>
          <button class="btn btn-primary btn-sm btn-block" onclick="quickLogThisFood(${food.food_id})">
            + Add to Plan
          </button>
        </div>
      `;
      grid.appendChild(card);
    });

  } catch (e) {
    console.error('Error loading family recommendations:', e);
  }
}

function quickLogThisFood(foodId) {
  selectedFoodIdsForMeal.clear();
  selectedFoodIdsForMeal.add(foodId);
  navigateTo('meal-logging');
  showToast('Food selected. Choose meal type and save!', 'info');
}

// ------------------------------------------------------------------------------
// Meal History (SQL Multi-Table JOINs)
// ------------------------------------------------------------------------------
async function loadMealHistory() {
  const tbody = document.getElementById('mealHistoryTableBody');
  if (!tbody) return;

  try {
    const res = await fetch('/api/meals/history');
    const data = await res.json();
    if (!res.ok) throw new Error(data.error);

    const history = data.history || [];
    tbody.innerHTML = '';

    if (history.length === 0) {
      tbody.innerHTML = '<tr><td colspan="6" style="text-align: center; padding: 24px;">No meal logs recorded yet.</td></tr>';
      return;
    }

    history.forEach(row => {
      const tr = document.createElement('tr');
      tr.innerHTML = `
        <td><strong>${escapeHtml(row.meal_date)}</strong></td>
        <td>${escapeHtml(row.member_name)}</td>
        <td><span class="food-badge badge-healthy" style="position:static;">${escapeHtml(row.meal_type)}</span></td>
        <td>${escapeHtml(row.foods_display)}</td>
        <td>${escapeHtml(row.quantities_display)}</td>
        <td>~${row.total_calories} kcal</td>
      `;
      tbody.appendChild(tr);
    });

  } catch (err) {
    console.error('Error loading meal history:', err);
  }
}

// ------------------------------------------------------------------------------
// Analytics & Dashboard Stats (SQL GROUP BY, HAVING, AGGREGATE FUNCTIONS)
// ------------------------------------------------------------------------------
async function loadDashboardStats() {
  try {
    const res = await fetch('/api/analytics/');
    const data = await res.json();
    if (!res.ok) return;

    const summary = data.summary || {};
    const totalMeals = summary.total_meals || 0;
    const healthyMeals = summary.healthy_count || 0;

    const dashTotal = document.getElementById('dashTotalMeals');
    const dashHealthy = document.getElementById('dashHealthyMeals');
    const dashFav = document.getElementById('dashFavFoods');

    if (dashTotal) dashTotal.textContent = totalMeals;
    if (dashHealthy) dashHealthy.textContent = healthyMeals;

    // Likes count from preferences_summary
    let favCount = 0;
    (data.preferences_summary || []).forEach(p => {
      if (p.preference_type === 'Like') favCount = p.count;
    });
    if (dashFav) dashFav.textContent = favCount;

  } catch (e) {
    console.error('Error loading dashboard stats:', e);
  }
}

async function loadAnalytics() {
  try {
    const res = await fetch('/api/analytics/');
    const data = await res.json();
    if (!res.ok) throw new Error(data.error);

    const summary = data.summary || {};
    document.getElementById('analyticsTotalMeals').textContent = summary.total_meals || 0;
    document.getElementById('analyticsHealthyMeals').textContent = summary.healthy_count || 0;
    document.getElementById('analyticsJunkMeals').textContent = summary.junk_count || 0;

    // Category Distribution Bars
    const catContainer = document.getElementById('categoryDistBars');
    catContainer.innerHTML = '';
    const categories = data.category_distribution || [];
    if (categories.length === 0) {
      catContainer.innerHTML = '<p style="color:#718274;">No logged food items to analyze yet.</p>';
    } else {
      categories.forEach(c => {
        const row = document.createElement('div');
        row.className = 'bar-row';
        row.innerHTML = `
          <div class="bar-labels">
            <span>${escapeHtml(c.health_category)}</span>
            <span>${c.percentage || 0}% (${c.count} items)</span>
          </div>
          <div class="bar-track">
            <div class="bar-fill" style="width: ${c.percentage || 0}%; background: ${c.health_category === 'Healthy' ? '#2E7D32' : (c.health_category === 'Junk' ? '#C62828' : '#F57F17')};"></div>
          </div>
        `;
        catContainer.appendChild(row);
      });
    }

    // Most Eaten Foods
    const topFoodsContainer = document.getElementById('mostEatenBars');
    topFoodsContainer.innerHTML = '';
    const topFoods = data.top_foods || [];
    if (topFoods.length === 0) {
      topFoodsContainer.innerHTML = '<p style="color:#718274;">No meal records available yet.</p>';
    } else {
      const maxCount = Math.max(...topFoods.map(f => f.times_eaten), 1);
      topFoods.forEach(f => {
        const pct = Math.round((f.times_eaten / maxCount) * 100);
        const row = document.createElement('div');
        row.className = 'bar-row';
        row.innerHTML = `
          <div class="bar-labels">
            <span>${escapeHtml(f.food_name)}</span>
            <span>${f.times_eaten} time(s)</span>
          </div>
          <div class="bar-track">
            <div class="bar-fill" style="width: ${pct}%;"></div>
          </div>
        `;
        topFoodsContainer.appendChild(row);
      });
    }

    // Member-wise Breakdown Table
    const memberTbody = document.getElementById('memberStatsTableBody');
    memberTbody.innerHTML = '';
    const memberStats = data.member_statistics || [];
    if (memberStats.length === 0) {
      memberTbody.innerHTML = '<tr><td colspan="4" style="text-align:center;">No data available.</td></tr>';
    } else {
      memberStats.forEach(m => {
        const tr = document.createElement('tr');
        tr.innerHTML = `
          <td><strong>${escapeHtml(m.member_name)}</strong></td>
          <td>${m.meals_logged}</td>
          <td>${m.items_logged}</td>
          <td><span class="food-badge badge-healthy" style="position:static;">${m.healthy_meals || 0} items</span></td>
        `;
        memberTbody.appendChild(tr);
      });
    }

  } catch (err) {
    console.error('Error loading analytics:', err);
  }
}

// ------------------------------------------------------------------------------
// Utilities
// ------------------------------------------------------------------------------
function showToast(msg, type = 'info') {
  const container = document.getElementById('toastContainer');
  if (!container) return;
  const toast = document.createElement('div');
  toast.className = `toast ${type}`;
  toast.textContent = msg;
  container.appendChild(toast);
  setTimeout(() => toast.remove(), 3500);
}

function escapeHtml(str) {
  if (!str) return '';
  return String(str)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#039;');
}

function debounce(func, wait) {
  let timeout;
  return function executedFunction(...args) {
    const later = () => {
      clearTimeout(timeout);
      func(...args);
    };
    clearTimeout(timeout);
    timeout = setTimeout(later, wait);
  };
}

