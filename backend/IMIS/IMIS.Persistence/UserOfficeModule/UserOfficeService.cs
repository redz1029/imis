using Base.Pagination;
using Base.Primitives;
using IMIS.Application.UserOfficeModule;
using IMIS.Domain;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;

namespace IMIS.Persistence.UserOfficeModule
{
    public class UserOfficeService : IUserOfficeService
    {
        private readonly IUserOfficeRepository _repository;
        private readonly UserManager<User> _userManager;

        public UserOfficeService(IUserOfficeRepository repository, UserManager<User> userManager)          
        {
            _repository = repository;
            _userManager = userManager;
        }
        public async Task<UserOfficeDto?> GetOfficeHeadAsync(int officeId, CancellationToken cancellationToken)
        {
            var userOffice = await _repository.GetOfficeHeadAsync(officeId, cancellationToken).ConfigureAwait(false);

            if (userOffice == null)
            {
                return null;
            }

            var user = await _userManager.FindByIdAsync(userOffice.UserId);

            var fullName = user == null
                ? null
                : string.Join(" ", new[]
                {
                    user.Prefix,
                    user.FirstName,
                    user.MiddleName,
                    user.LastName,
                    user.Suffix
                }.Where(s => !string.IsNullOrWhiteSpace(s)));

            return new UserOfficeDto
            {
                Id = userOffice.Id,
                UserId = userOffice.UserId,
                OfficeId = userOffice.OfficeId,
                IsActive = userOffice.IsActive,
                IsOfficeHead = userOffice.IsOfficeHead,
                FullName = fullName,
                Position = user?.Position
            };
        }
        public async Task<List<UserOfficeDto>?> FilteByName(string name, int userOfficeNoOfResults, CancellationToken cancellationToken)
        {
            var userOffice = await _repository.FilteByName(name, userOfficeNoOfResults, cancellationToken).ConfigureAwait(false);
            return userOffice != null && userOffice.Count() > 0 ? userOffice.Select(a => new UserOfficeDto(a)).ToList() : null;
        }
        public async Task<bool> SoftDeleteAsync(int id, CancellationToken cancellationToken)
        {
            var userOffice = await _repository.GetByIdForSoftDeleteAsync(id, cancellationToken);
            if (userOffice == null)
                return false;

            userOffice.IsDeleted = true;

            var context = _repository.GetDbContext();
            await context.SaveChangesAsync(cancellationToken);

            return true;
        }       
        public async Task<DtoPageList<UserOfficeDto, UserOffices, int>> GetPaginatedAsync(int page, int pageSize, CancellationToken cancellationToken)
        {
            var userOffice = await _repository.GetPaginatedAsync(page, pageSize, cancellationToken).ConfigureAwait(false);
            if (userOffice.TotalCount == 0)
                return null!;
            return DtoPageList<UserOfficeDto, UserOffices, int>.Create(userOffice.Items, page, pageSize, userOffice.TotalCount);
        }
        public async Task<UserOfficeDto?> GetByIdAsync(int id, CancellationToken cancellationToken)
        {            
            var userOffice = await _repository.GetByIdAsync(id, cancellationToken).ConfigureAwait(false);

            if (userOffice == null)
            {
                return null; 
            }
          
            var user = await _userManager.FindByIdAsync(userOffice.UserId);

            if (user == null)
            {               
                return new UserOfficeDto
                {
                    Id = userOffice.Id,
                    UserId = userOffice.UserId,
                    OfficeId = userOffice.OfficeId,
                    IsActive = userOffice.IsActive,
                    IsOfficeHead = userOffice.IsOfficeHead
                };
            }            
            return new UserOfficeDto
            {
                Id = userOffice.Id,
                UserId = userOffice.UserId,
                OfficeId = userOffice.OfficeId,
                IsActive = userOffice.IsActive,
                IsOfficeHead = userOffice.IsOfficeHead,
                FirstName = user.FirstName,
                MiddleName = user.MiddleName,
                LastName = user.LastName,
                Prefix = user.Prefix,
                Suffix = user.Suffix,
                Position = user.Position
            };
        }
        public async Task<List<UserOfficeDto>?> GetAllAsync(CancellationToken cancellationToken)
        {         
            var userOffices = await _repository.GetAll(cancellationToken).ConfigureAwait(false);

            if (userOffices == null || !userOffices.Any())
            {
                return null;
            }
            
            var userIds = userOffices.Select(o => o.UserId).Distinct().ToList();
            var users = await _userManager.Users.Where(u => userIds.Contains(u.Id)).ToListAsync(cancellationToken);
            var userOfficeDtos = userOffices.Select(o => new UserOfficeDto(o, users)).ToList();
            return userOfficeDtos.ToList();
        }        
        public async Task SaveOrUpdateAsync<TEntity, TId>(BaseDto<TEntity, TId> dto, CancellationToken cancellationToken) where TEntity : Entity<TId>
        {

            var ODto = dto as UserOfficeDto;
            if (ODto == null) throw new ArgumentException("Invalid DTO type.");

            // --- Validate only 1 Office Head per office
            if (ODto.IsOfficeHead)
            {
                var existingHead = await _repository.GetAll(cancellationToken);
                if (existingHead.Any(u => u.OfficeId == ODto.OfficeId && u.IsOfficeHead && u.Id != ODto.Id))
                {
                    throw new Exception("Only one Office Head is allowed per office.");
                }
            }

            var userOffice = ODto!.ToEntity();

            if (userOffice.Id == 0)
                _repository.Add(userOffice);
            else
                await _repository.UpdateAsync(userOffice, userOffice.Id, cancellationToken).ConfigureAwait(false);

            await _repository.SaveOrUpdateAsync(userOffice, cancellationToken).ConfigureAwait(false);
        }
    }
}
